import Foundation
import AVFoundation
import AudioToolbox
import MediaPlayer
import UIKit
import Combine

enum RepeatMode: String {
    case off, all, one
}

/// Разделяемый между аудиопотоком и основным актором счётчик обновлений FFT.
private final class LevelBox {
    var lastUpdate: TimeInterval = 0
}

@MainActor
final class PlayerEngine: ObservableObject {
    @Published private(set) var speed: Float = 1.0
    @Published private(set) var isPlaying = false
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var duration: TimeInterval = 0
    @Published private(set) var current: Track?
    @Published private(set) var audioInfo = "MP3"
    let visualizer = VisualizerState()
    @Published private(set) var playlistIndex = 0
    @Published private(set) var playlistCount = 0
    @Published private(set) var playlistRemaining: TimeInterval = 0
    @Published private(set) var playlistPercent: Int = 0
    @Published private(set) var nextTrackTitle = "—"
    let clock = PlaybackClock()

    var tracks: [Track] { playlist }
    @Published var loopA: TimeInterval?
    @Published var loopB: TimeInterval?
    @Published var repeatMode: RepeatMode {
        didSet { UserDefaults.standard.set(repeatMode.rawValue, forKey: "repeatMode") }
    }
    @Published var volume: Float = 1.0 {
        didSet { engine.mainMixerNode.volume = volume }
    }
    @Published var lastError: String?

    private var engine = AVAudioEngine()
    private var playerNode = AVAudioPlayerNode()
    private var varispeed = AVAudioUnitVarispeed()
    private var timePitch = AVAudioUnitTimePitch()
    private var file: AVAudioFile?
    private var playlist: [Track] = []
    private var seekOffset: TimeInterval = 0
    private var engineStarted = false
    private var wasPlayingBeforeInterruption = false
    private var lastReportedSecond = -1
    private var lastSampleTime: AVAudioFramePosition = -1
    private var stalledTicks = 0
    private let levelBox = LevelBox()
    private var timer: AnyCancellable?
    private var fastTimer: AnyCancellable?

    init() {
        let savedSpeed = UserDefaults.standard.float(forKey: "playbackSpeed")
        speed = (0.5...2.0).contains(savedSpeed) ? savedSpeed : 1.0
        let savedRepeat = UserDefaults.standard.string(forKey: "repeatMode") ?? ""
        repeatMode = RepeatMode(rawValue: savedRepeat) ?? .off

        configureSession()
        setupEngine()
        ensureEngineRunning()
        setupRemoteCommands()
        observeAudioSession()

        // Реже обновляем UI: экономия батареи по сравнению с 0.12 с.
        timer = Timer.publish(every: 0.5, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.tick() }

        // 60 Гц только для «плоского» времени — без @Published и без перерисовки SwiftUI.
        fastTimer = Timer.publish(every: 1.0 / 60, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.updateClock() }
    }

    private func setupEngine() {
        engine.attach(playerNode)
        engine.attach(varispeed)
        engine.attach(timePitch)
        engine.connect(playerNode, to: varispeed, format: nil)
        engine.connect(varispeed, to: timePitch, format: nil)
        engine.connect(timePitch, to: engine.mainMixerNode, format: nil)
        varispeed.rate = speed
        timePitch.pitch = 0
        engine.mainMixerNode.volume = volume

        // FFT-визуализатор: обновляем levels не чаще 10 раз в секунду.
        let box = levelBox
        engine.mainMixerNode.installTap(onBus: 0, bufferSize: 256, format: nil) { [weak self, weak box] buffer, _ in
            guard let box, let data = buffer.floatChannelData?[0] else { return }
            let now = Date().timeIntervalSince1970
            // Возвращаем 60 FPS: батарею съедал не визуализатор, а лавина импорта.
            guard now - box.lastUpdate > 1.0 / 30 else { return }
            box.lastUpdate = now

            let count = min(Int(buffer.frameLength), 256)
            let samples = (0..<count).map { data[$0] }
            let magnitudes = FFT.magnitudes(samples)
            let peak = magnitudes.max() ?? 1
            let bands = [(1, 2), (3, 4), (5, 7), (8, 12), (13, 20), (21, 45)]
            let values: [Float] = bands.map { lower, upper in
                let top = min(upper, magnitudes.count - 1)
                guard top >= lower else { return 0.05 }
                let average = (lower...top).reduce(Float(0)) { $0 + magnitudes[$1] } / Float(top - lower + 1)
                return min(1, max(0.05, average / max(peak, 0.0001) * 1.8))
            }
            DispatchQueue.main.async { self?.visualizer.levels = values }
        }
    }

    private func ensureEngineRunning() {
        if engine.isRunning {
            engineStarted = true
            return
        }
        do {
            engine.prepare()
            try engine.start()
            engineStarted = true
            engine.mainMixerNode.volume = volume
        } catch {
            lastError = "Аудио движок: \(error.localizedDescription)"
        }
    }

    private func observeAudioSession() {
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                // НЕ вызываем setCategory/setActive здесь — это порождает новое route change и вешает main thread.
                self.ensureEngineRunning()
                if self.isPlaying && !self.playerNode.isPlaying {
                    self.playerNode.play()
                }
                self.wasPlayingBeforeInterruption = false
                // Маршрут может переключиться чуть позже — повторяем через 0.5 и 1.5 с.
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    if self.isPlaying && !self.playerNode.isPlaying { self.playerNode.play() }
                    try? await Task.sleep(nanoseconds: 1_000_000_000)
                    if self.isPlaying && !self.playerNode.isPlaying { self.recoverPlayback() }
                }
            }
        }

        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            Task { @MainActor in
                guard let self,
                      let raw = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                      let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
                switch type {
                case .began:
                    self.wasPlayingBeforeInterruption = self.playerNode.isPlaying
                    self.playerNode.pause()
                    self.isPlaying = false
                case .ended:
                    try? AVAudioSession.sharedInstance().setActive(true)
                    self.ensureEngineRunning()
                    if self.wasPlayingBeforeInterruption && !self.playerNode.isPlaying {
                        self.playerNode.play()
                        self.isPlaying = true
                    }
                    self.wasPlayingBeforeInterruption = false
                }
            }
        }

        // Полный сброс аудиосервисов (часто после смены bluetooth-маршрута) — граф нужно пересоздать.
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.mediaServicesWereResetNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.rebuildAudioGraph() }
        }
    }

    private func rebuildAudioGraph() {
        let wasPlaying = isPlaying
        let savedTrack = current
        let savedTime = currentTime

        engine.stop()
        engine = AVAudioEngine()
        playerNode = AVAudioPlayerNode()
        varispeed = AVAudioUnitVarispeed()
        timePitch = AVAudioUnitTimePitch()
        file = nil
        engineStarted = false

        configureSession()
        setupEngine()
        ensureEngineRunning()

        if let savedTrack {
            play(savedTrack)
            seek(to: savedTime)
            isPlaying = wasPlaying
            if !wasPlaying { playerNode.pause() }
        }
    }

    func setPlaylist(_ tracks: [Track]) {
        playlist = tracks
        restoreLastTrackIfNeeded()
        refreshPlaylistInfo()
    }

    private func restoreLastTrackIfNeeded() {
        guard current == nil,
              let savedName = UserDefaults.standard.string(forKey: "lastTrackName"),
              let track = playlist.first(where: { $0.url.lastPathComponent == savedName }) else { return }
        do {
            let audioFile = try AVAudioFile(forReading: track.url)
            file = audioFile
            duration = Double(audioFile.length) / audioFile.processingFormat.sampleRate
            audioInfo = makeInfo(for: track, sampleRate: audioFile.processingFormat.sampleRate)
            current = track
            currentTime = min(UserDefaults.standard.double(forKey: "lastPosition"), duration)
        } catch {
            // Трек исчез — просто не восстанавливаем.
        }
    }

    private func persistState() {
        guard let current else { return }
        UserDefaults.standard.set(current.url.lastPathComponent, forKey: "lastTrackName")
        UserDefaults.standard.set(currentTime, forKey: "lastPosition")
    }

    private func playlistTotals() -> (index: Int, total: TimeInterval, elapsed: TimeInterval, remaining: TimeInterval, percent: Int) {
        guard !playlist.isEmpty, let current else {
            return (0, 0, 0, 0, 0)
        }
        let index = playlist.firstIndex(where: { $0 == current }) ?? 0
        let total = playlist.reduce(TimeInterval(0)) { $0 + ($1.duration ?? 0) }
        let before = playlist[..<index].reduce(TimeInterval(0)) { $0 + ($1.duration ?? 0) }
        let elapsed = min(before + currentTime, total)
        return (index, total, elapsed, max(0, total - elapsed), total > 0 ? Int(elapsed / total * 100) : 0)
    }

    private func refreshPlaylistInfo() {
        let info = playlistTotals()
        playlistIndex = playlist.isEmpty ? 0 : info.index + 1
        playlistCount = playlist.count
        playlistRemaining = info.remaining
        playlistPercent = info.percent
        nextTrackTitle = playlist.isEmpty ? "—" : playlist[(info.index + 1) % playlist.count].title
        clock.playlistRemaining = info.remaining
        clock.playlistPercent = info.percent
    }

    private func updateClock() {
        guard let file, playerNode.isPlaying,
              let nodeTime = playerNode.lastRenderTime,
              let playerTime = playerNode.playerTime(forNodeTime: nodeTime) else { return }
        let elapsed = seekOffset + Double(playerTime.sampleTime) / file.processingFormat.sampleRate
        clock.currentTime = min(max(elapsed, 0), duration)
        let info = playlistTotals()
        let remaining = max(0, info.remaining - (clock.currentTime - currentTime))
        clock.playlistRemaining = remaining
        clock.playlistPercent = info.total > 0 ? Int(min(info.elapsed + (clock.currentTime - currentTime), info.total) / info.total * 100) : 0
    }

    func setSpeed(_ value: Float) {
        let clamped = min(2.0, max(0.5, value))
        guard abs(clamped - speed) > 0.0001 else { return }
        speed = clamped
        UserDefaults.standard.set(clamped, forKey: "playbackSpeed")
        varispeed.rate = clamped
        updateNowPlaying()
    }

    func setLoopA() { loopA = currentTime }
    func setLoopB() { loopB = currentTime }
    func clearLoops() { loopA = nil; loopB = nil }

    func cycleRepeat() {
        switch repeatMode {
        case .off: repeatMode = .all
        case .all: repeatMode = .one
        case .one: repeatMode = .off
        }
    }

    func play(_ track: Track) {
        let reachable = try? track.url.checkResourceIsReachable()
        if reachable != true {
            lastError = "Файл недоступен: \(track.url.path)"
            return
        }
        print("[2:40 FM] play: \(track.url.path)")

        do {
            let audioFile = try AVAudioFile(forReading: track.url)
            file = audioFile
            duration = Double(audioFile.length) / audioFile.processingFormat.sampleRate
            audioInfo = makeInfo(for: track, sampleRate: audioFile.processingFormat.sampleRate)

            ensureEngineRunning()
            playerNode.stop()
            seekOffset = 0
            playerNode.scheduleFile(audioFile, at: nil)
            playerNode.play()
            isPlaying = true

            current = track
            currentTime = 0
            lastReportedSecond = -1
            lastError = nil
            refreshPlaylistInfo()
            persistState()
            updateNowPlaying()
        } catch {
            lastError = "Не удалось открыть трек: \(error.localizedDescription)"
        }
    }

    func next() {
        guard !playlist.isEmpty else { return }
        guard let index = playlist.firstIndex(where: { $0 == current }) else {
            play(playlist[0])
            return
        }
        play(playlist[(index + 1) % playlist.count])
    }

    func previous() {
        if currentTime > 3 {
            seek(to: 0)
            return
        }
        guard !playlist.isEmpty else { return }
        guard let index = playlist.firstIndex(where: { $0 == current }) else {
            play(playlist[0])
            return
        }
        play(playlist[(index - 1 + playlist.count) % playlist.count])
    }

    func toggle() {
        guard current != nil else { return }
        if playerNode.isPlaying {
            playerNode.pause()
            isPlaying = false
        } else {
            ensureEngineRunning()
            playerNode.play()
            isPlaying = true
        }
        updateNowPlaying()
    }

    func seek(to value: TimeInterval) {
        guard let file else { return }
        let sampleRate = file.processingFormat.sampleRate
        let target = min(max(value, 0), duration)
        let startFrame = AVAudioFramePosition(target * sampleRate)
        let wasPlaying = isPlaying

        playerNode.stop()
        if startFrame < file.length {
            let frames = AVAudioFrameCount(file.length - startFrame)
            playerNode.scheduleSegment(file, startingFrame: startFrame, frameCount: frames, at: nil)
            seekOffset = target
        } else {
            seekOffset = duration
        }
        currentTime = target
        lastReportedSecond = Int(target)
        if wasPlaying { playerNode.play() }
        isPlaying = wasPlaying
        updateNowPlaying()
    }

    private func tick() {
        guard let file, isPlaying else { return }
        if !playerNode.isPlaying {
            stalledTicks += 1
            if stalledTicks >= 4 { recoverPlayback() }
            return
        }
        guard let nodeTime = playerNode.lastRenderTime,
              let playerTime = playerNode.playerTime(forNodeTime: nodeTime) else {
            stalledTicks += 1
            if stalledTicks >= 4 { recoverPlayback() }
            return
        }
        let sample = playerTime.sampleTime
        if sample == lastSampleTime {
            stalledTicks += 1
            if stalledTicks >= 6 { recoverPlayback() }
        } else {
            stalledTicks = 0
            lastSampleTime = sample
        }
        let elapsed = seekOffset + Double(sample) / file.processingFormat.sampleRate
        currentTime = min(max(elapsed, 0), duration)

        if let a = loopA, let b = loopB, b > a, currentTime >= b {
            seek(to: a)
            return
        }

        if duration > 0, currentTime >= duration - 0.2 {
            switch repeatMode {
            case .one: seek(to: 0)
            case .all: next()
            case .off:
                playerNode.pause()
                isPlaying = false
                updateNowPlaying()
            }
            return
        }

        let second = Int(currentTime)
        if second != lastReportedSecond {
            lastReportedSecond = second
            refreshPlaylistInfo()
            persistState()
            updateNowPlaying()
        }
    }

    /// Самовосстановление после потери аудиомаршрута — вместо ручного play/pause.
    private func recoverPlayback() {
        guard let file, isPlaying else { return }
        let saved = currentTime
        stalledTicks = 0
        lastSampleTime = -1
        playerNode.stop()
        try? AVAudioSession.sharedInstance().setActive(true)
        ensureEngineRunning()
        let sampleRate = file.processingFormat.sampleRate
        let startFrame = AVAudioFramePosition(saved * sampleRate)
        if startFrame < file.length {
            playerNode.scheduleSegment(
                file,
                startingFrame: startFrame,
                frameCount: AVAudioFrameCount(file.length - startFrame),
                at: nil
            )
        }
        playerNode.play()
    }

    private func makeInfo(for track: Track, sampleRate: Double) -> String {
        let rate = bitrateKilobits(of: track.url) ?? 0
        return String(format: "%@ • %d кБит/с • %.1f кГц",
                      track.url.pathExtension.uppercased(), rate, sampleRate / 1000)
    }

    /// Берём настоящий битрейт из заголовка файла, а не из размера файла/длительности.
    private func bitrateKilobits(of url: URL) -> Int? {
        var fileID: AudioFileID?
        guard AudioFileOpenURL(url as CFURL, .readPermission, 0, &fileID) == noErr,
              let fileID else { return nil }
        defer { AudioFileClose(fileID) }

        var bitrate: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioFileGetProperty(fileID, kAudioFilePropertyBitRate, &size, &bitrate) == noErr else { return nil }
        return Int(bitrate) / 1000
    }

    private func configureSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            lastError = "Аудиосессия: \(error.localizedDescription)"
        }
    }

    private func setupRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.isEnabled = true
        center.pauseCommand.isEnabled = true
        center.nextTrackCommand.isEnabled = true
        center.previousTrackCommand.isEnabled = true
        center.changePlaybackPositionCommand.isEnabled = true

        center.playCommand.addTarget { [weak self] _ in
            guard let self else { return .noActionableNowPlayingItem }
            if self.current == nil { return .noActionableNowPlayingItem }
            self.toggle()
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            guard let self else { return .noActionableNowPlayingItem }
            self.toggle()
            return .success
        }
        center.nextTrackCommand.addTarget { [weak self] _ in
            self?.next()
            return .success
        }
        center.previousTrackCommand.addTarget { [weak self] _ in
            self?.previous()
            return .success
        }
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let event = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            self?.seek(to: event.positionTime)
            return .success
        }
    }

    private func updateNowPlaying() {
        guard let current else { return }
        let center = MPNowPlayingInfoCenter.default()
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: current.title,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: 1.0
        ]
        if let artist = current.artist {
            info[MPMediaItemPropertyArtist] = artist
        }
        if duration > 0 {
            info[MPMediaItemPropertyPlaybackDuration] = duration
        }
        if let data = current.artworkData, let image = UIImage(data: data) {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
        }
        center.nowPlayingInfo = info
        center.playbackState = isPlaying ? .playing : .paused
    }
}
