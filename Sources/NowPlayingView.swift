import SwiftUI

struct NowPlayingView: View {
    @EnvironmentObject var player: PlayerEngine
    @Environment(\.dismiss) private var dismiss
    @State private var showSettings = false

    private var progressPercent: Int {
        guard player.duration > 0 else { return 0 }
        return Int((player.currentTime / player.duration) * 100)
    }

    private var repeatIcon: String {
        switch player.repeatMode {
        case .off: return "repeat"
        case .all: return "repeat"
        case .one: return "repeat.1"
        }
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hue: 0.52, saturation: 0.28, brightness: 0.16),
                         Color(hue: 0.92, saturation: 0.30, brightness: 0.10)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 16) {
                if let track = player.current {
                    ArtworkView(track: track, size: min(340, UIScreen.main.bounds.width - 56))
                        .shadow(radius: 24, y: 12)

                    VisualizerView(levels: player.levels, height: 32)

                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(track.title)
                                .font(.title2.bold())
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(track.artist ?? "Без исполнителя")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.65))
                                .lineLimit(1)
                        }
                        Spacer()
                        Button { showSettings = true } label: {
                            Image(systemName: "gearshape.fill")
                                .font(.title3)
                                .foregroundStyle(.white.opacity(0.85))
                        }
                        .buttonStyle(.borderless)
                    }
                    .padding(.horizontal, 4)

                    HStack {
                        Text("\(formatTime(player.duration)) • \(player.audioInfo)")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.7))
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                    VStack(spacing: 6) {
                        ProgressBar(
                            value: Binding(
                                get: { player.currentTime },
                                set: { player.seek(to: $0) }
                            ),
                            range: 0...max(player.duration, 1),
                            height: 12
                        )
                        HStack {
                            Text(formatTime(player.currentTime))
                            Spacer()
                            Text("\(progressPercent) %")
                            Spacer()
                            Text("-" + formatTime(max(player.duration - player.currentTime, 0)))
                        }
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.65))
                    }
                    .padding(.horizontal, 4)

                    HStack(spacing: 26) {
                        Button { } label: {
                            Image(systemName: "shuffle").foregroundStyle(.white.opacity(0.7))
                        }
                        Button { player.previous() } label: {
                            Image(systemName: "backward.fill").font(.title2)
                        }
                        Button { player.toggle() } label: {
                            Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(.white)
                        }
                        Button { player.next() } label: {
                            Image(systemName: "forward.fill").font(.title2)
                        }
                        Button { player.cycleRepeat() } label: {
                            Image(systemName: repeatIcon)
                                .foregroundStyle(player.repeatMode == .off ? Color.white.opacity(0.7) : Color.musicRed)
                        }
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.white)

                    VStack(spacing: 8) {
                        settingsRow(
                            icon: "speedometer",
                            title: "Скорость воспроизведения",
                            value: "\(Int((player.speed * 100).rounded())) %"
                        )
                        settingsRow(
                            icon: "music.note",
                            title: "Тональность",
                            value: String(format: "%+.2f пт.", player.pitchSemitones)
                        )
                    }

                    HStack(spacing: 10) {
                        Image(systemName: "speaker.fill").font(.caption2)
                        ProgressBar(
                            value: Binding(
                                get: { Double(player.volume) },
                                set: { player.volume = Float($0) }
                            ),
                            range: 0...1,
                            color: .white.opacity(0.85),
                            height: 12
                        )
                        Image(systemName: "speaker.wave.3.fill").font(.caption2)
                    }
                    .foregroundStyle(.white.opacity(0.75))
                    .padding(.horizontal, 4)
                } else {
                    Spacer()
                    Text("Выбери трек в библиотеке")
                        .foregroundStyle(.white.opacity(0.7))
                    Spacer()
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .sheet(isPresented: $showSettings) { SpeedView() }
        .presentationDetents([.large])
    }

    private func settingsRow(icon: String, title: String, value: String) -> some View {
        Button { showSettings = true } label: {
            HStack {
                Image(systemName: icon)
                    .frame(width: 20)
                Text(title)
                Spacer()
                Text(value)
                    .foregroundStyle(Color.musicRed)
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.5))
            }
            .font(.subheadline)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
    }
}
