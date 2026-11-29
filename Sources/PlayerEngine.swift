import Foundation
import AVFoundation
import MediaPlayer
import Combine

@MainActor
final class PlayerEngine: ObservableObject {
    /// Скорость 0.5–2.0. Через AVAudioUnitVarispeed меняет и темп, и тон (как магнитофон).
    @Published private(set) var speed: Float = 1.0
    /// Дополнительный сдвиг тона в полутонах (-12...+12), шаг 0.01.
    @Published private(set) var pitchSemitones: Float = 0.0
    @Published private(set) var isPlaying = false
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var duration: TimeInterval = 0
    @Published private(set) var current: Track?
    @Published private(set) var audioInfo = "MP3"
    @Published var volume: Float = 1.0 {
        didSet { engine.mainMixerNode.volume = volume }
    }
    @Published var lastError: String?

    private let engine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private let varispeed = AVAudioUnitVarispeed()
    private let timePitch = AVAudioUnitTimePitch()
    private var file: AVAudioFile?
    private var engineStarted = false
    private var timer: AnyCancellable?

    init() {
        setupEngine()
        configureSession()
        setupRemoteCommands()
        timer = Timer.publish(every: 0.15, on: .main, in: .common)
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
    }

    private func startEngineIfNeeded() {
        guard !engineStarted else { return }
        do {
            try engine.start()
            engineStarted = true
        } catch {
            lastError = "АudioEngine: \(error.localizedDescription)"
        }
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

    func play(_ track: Track) {
        do {
            let audioFile = try AVAudioFile(forReading: track.url)
            file = audioFile
            let sampleRate = audioFile.processingFormat.sampleRate
            duration = Double(audioFile.length) / sampleRate
            audioInfo = makeInfo(for: track, sampleRate: sampleRate)

            startEngineIfNeeded()
            playerNode.stop()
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
        }
        currentTime = target
        if wasPlaying { playerNode.play() }
        updateNowPlaying()
    }

    func skip(_ seconds: TimeInterval) {
        seek(to: currentTime + seconds)
    }

    private func tick() {
        guard isPlaying, let file else { return }
        guard let nodeTime = playerNode.lastRenderTime,
              let playerTime = playerNode.playerTime(forNodeTime: nodeTime) else { return }
        let elapsed = Double(playerTime.sampleTime) / file.processingFormat.sampleRate
        currentTime = min(max(elapsed, 0), duration)
        updateNowPlaying()
    }

    private func makeInfo(for track: Track, sampleRate: Double) -> String {
        let bytes = (try? FileManager.default.attributesOfItem(atPath: track.url.path)[.size] as? NSNumber)?.doubleValue ?? 0
        let bitrate = duration > 0 ? Int(bytes * 8 / duration / 1000) : 0
        return String(format: "MP3 • %d кбит/с • %.1f кГц", bitrate, sampleRate / 1000)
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
