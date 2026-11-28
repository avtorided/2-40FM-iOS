import Foundation
import AVFoundation
import MediaPlayer
import Combine

@MainActor
final class PlayerEngine: ObservableObject {
    /// Тон привязан к скорости: AVAudioPlayer меняет pitch вместе с rate.
    @Published private(set) var speed: Float = 1.0
    @Published private(set) var isPlaying = false
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var duration: TimeInterval = 0
    @Published private(set) var current: Track?
    @Published var lastError: String?

    private var player: AVAudioPlayer?
    private var timer: AnyCancellable?

    init() {
        configureSession()
        setupRemoteCommands()
        timer = Timer.publish(every: 0.25, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.tick() }
    }

    /// Единая точка изменения скорости: ограничиваем диапазон и не трогаем @Published из didSet.
    func setSpeed(_ value: Float) {
        let clamped = min(2.0, max(0.5, value))
        guard abs(clamped - speed) > 0.0001 else { return }
        speed = clamped
        applyRate()
    }

    func nudgeSpeed(_ delta: Float) {
        setSpeed(speed + delta)
    }

    private func applyRate() {
        guard let player else { return }
        player.rate = speed
        updateNowPlaying()
    }

    func play(_ track: Track) {
        do {
            let p = try AVAudioPlayer(contentsOf: track.url)
            p.enableRate = true   // без этого скорость не применится
            p.rate = speed
            p.play()
            player = p
            current = track
            duration = p.duration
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
        guard let player else { return }
        if player.isPlaying {
            player.pause()
            isPlaying = false
        } else {
            player.play()
            isPlaying = true
        }
        updateNowPlaying()
    }

    func seek(to value: TimeInterval) {
        guard let player else { return }
        player.currentTime = value
        currentTime = value
        updateNowPlaying()
    }

    func skip(_ seconds: TimeInterval) {
        seek(to: min(max(currentTime + seconds, 0), duration))
    }

    private func tick() {
        guard let player, player.isPlaying else { return }
        currentTime = player.currentTime
        updateNowPlaying()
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
