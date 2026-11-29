import Foundation
import AVFoundation
import MediaPlayer
import Combine

enum RepeatMode: String {
    case off, all, one
}

@MainActor
final class PlayerEngine: ObservableObject {
    /// Скорость 0.5–2.0. Varispeed меняет и темп, и тон.
    @Published private(set) var speed: Float = 1.0
    /// Дополнительный сдвиг тона в полутонах (−12...+12), шаг 0.01.
    @Published private(set) var pitchSemitones: Float = 0.0
    @Published private(set) var isPlaying = false
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var duration: TimeInterval = 0
    @Published private(set) var current: Track?
    @Published private(set) var audioInfo = "MP3"
    @Published private(set) var levels: [Float] = Array(repeating: 0.05, count: 6)
    @Published var repeatMode: RepeatMode = .off
    @Published var volume: Float = 1.0 {
        didSet { engine.mainMixerNode.volume = volume }
    }
    @Published var lastError: String?

    private let engine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private let varispeed = AVAudioUnitVarispeed()
    private let timePitch = AVAudioUnitTimePitch()
    private var file: AVAudioFile?
    private var playlist: [Track] = []
    private var seekOffset: TimeInterval = 0
    private var engineStarted = false
    private var timer: AnyCancellable?

    init() {
        configureSession()
        setupEngine()
        startEngineIfNeeded()
        setupRemoteCommands()
        timer = Timer.publish(every: 0.12, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.tick() }
    }

    private func setupEngine() {
        engine.attach(playerNode)
        engine.attach(varispeed)
        engine.attach(timePitch)
        engine.connect(playerNode, to: varispeed, format: nil)
        engine.connect(varispeed, to: timePitch, format: nil)
        engine.connect(timePitch, to: engine.mainMixerNode, format: nil)
        varispeed.rate = speed
        timePitch.pitch = pitchSemitones * 100
        engine.mainMixerNode.volume = volume

        engine.mainMixerNode.installTap(onBus: 0, bufferSize: 4096, format: nil) { [weak self] buffer, _ in
            guard let self else { return }
            var sum: Float = 0
            if let data = buffer.floatChannelData?[0] {
                for index in 0..<Int(buffer.frameLength) {
                    sum += data[index] * data[index]
                }
            }
            let rms = buffer.frameLength > 0 ? sqrt(sum / Float(buffer.frameLength)) : 0
            let base = min(1.0, rms * 5.0)
            let now = Date().timeIntervalSince1970
            let values = (0..<6).map { index -> Float in
                let wobble = Float(0.55 + 0.45 * abs(sin(now * 7 + Double(index) * 1.3)))
                return max(0.04, base * wobble)
            }
            DispatchQueue.main.async { self.levels = values }
        }
    }

    private func startEngineIfNeeded() {
        guard !engineStarted else { return }
        do {
            engine.prepare()
            try engine.start()
            engineStarted = true
            engine.mainMixerNode.volume = volume
        } catch {
            lastError = "Аудио движок: \(error.localizedDescription)"
        }
    }

    func setPlaylist(_ tracks: [Track]) {
        playlist = tracks
    }

    func setSpeed(_ value: Float) {
        let clamped = min(2.0, max(0.5, value))
        guard abs(clamped - speed) > 0.0001 else { return }
        speed = clamped
        varispeed.rate = clamped
        updateNowPlaying()
    }

    func setPitch(_ semitones: Float) {
        let clamped = min(12.0, max(-12.0, semitones))
        guard abs(clamped - pitchSemitones) > 0.0001 else { return }
        pitchSemitones = clamped
        timePitch.pitch = clamped * 100
    }

    func cycleRepeat() {
        switch repeatMode {
        case .off: repeatMode = .all
        case .all: repeatMode = .one
        case .one: repeatMode = .off
        }
    }

    func play(_ track: Track) {
        do {
            let audioFile = try AVAudioFile(forReading: track.url)
            file = audioFile
            let sampleRate = audioFile.processingFormat.sampleRate
            duration = Double(audioFile.length) / sampleRate
            audioInfo = makeInfo(for: track, sampleRate: sampleRate)

            startEngineIfNeeded()
            playerNode.stop()
            seekOffset = 0
            playerNode.scheduleFile(audioFile, at: nil)
            playerNode.play()

            current = track
            currentTime = 0
            isPlaying = true
            lastError = nil
            updateNowPlaying()
        } catch {
            lastError = "Не удалось открыть трек: \(error.localizedDescription)"
            isPlaying = false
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
        if isPlaying {
            playerNode.pause()
            isPlaying = false
        } else {
            startEngineIfNeeded()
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
        if wasPlaying { playerNode.play() }
        updateNowPlaying()
    }

    private func tick() {
        guard isPlaying, let file else { return }
        guard let nodeTime = playerNode.lastRenderTime,
              let playerTime = playerNode.playerTime(forNodeTime: nodeTime) else { return }
        let elapsed = seekOffset + Double(playerTime.sampleTime) / file.processingFormat.sampleRate
        currentTime = min(max(elapsed, 0), duration)

        if duration > 0, currentTime >= duration - 0.08 {
            switch repeatMode {
            case .one: seek(to: 0)
            case .all: next()
            case .off:
                playerNode.pause()
                isPlaying = false
            }
        }
        updateNowPlaying()
    }

    private func makeInfo(for track: Track, sampleRate: Double) -> String {
        let bytes = (try? FileManager.default.attributesOfItem(atPath: track.url.path)[.size] as? NSNumber)?.doubleValue ?? 0
        let kiloBytes = bytes / 1000
        let rate = duration > 0 ? Int(kiloBytes * 8 / duration) : 0
        return String(format: "%@ • %d кБит/с • %.1f кГц",
                      track.url.pathExtension.uppercased(), rate, sampleRate / 1000)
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
        center.playCommand.addTarget { [weak self] _ in
            guard let self else { return .noActionableNowPlayingItem }
            if self.isPlaying { return .success }
            self.toggle()
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            guard let self else { return .noActionableNowPlayingItem }
            self.toggle()
            return .success
        }
    }

    private func updateNowPlaying() {
        guard let current else { return }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: current.title,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: Double(speed)
        ]
        if let artist = current.artist {
            info[MPMediaItemPropertyArtist] = artist
        }
        if duration > 0 {
            info[MPMediaItemPropertyPlaybackDuration] = duration
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}
