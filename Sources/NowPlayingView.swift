import SwiftUI

struct NowPlayingView: View {
    @EnvironmentObject var player: PlayerEngine
    @Environment(\.dismiss) private var dismiss
    @State private var showSettings = false

    private var progressPercent: Int {
        guard player.duration > 0 else { return 0 }
        return Int((player.currentTime / player.duration) * 100)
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

            VStack(spacing: 14) {
                HStack {
                    Spacer()
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape.fill")
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    .buttonStyle(.borderless)
                }
                .padding(.horizontal, 4)

                if let track = player.current {
                    ArtworkView(track: track, size: min(330, UIScreen.main.bounds.width - 56))
                        .shadow(radius: 22, y: 10)

                    VStack(spacing: 5) {
                        HStack(spacing: 8) {
                            Spacer()
                            VStack(spacing: 2) {
                                Text(track.title)
                                    .font(.title3.bold())
                                    .lineLimit(1)
                                Text(track.artist ?? "Без исполнителя")
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.7))
                                    .lineLimit(1)
                            }
                            VisualizerView(levels: player.levels, height: 30)
                                .frame(width: 56)
                            Spacer()
                        }
                        Text("\(formatTime(player.duration)) • \(player.audioInfo)")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.6))
                            .lineLimit(1)
                    }
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 10)
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    ProgressBar(
                        value: Binding(
                            get: { player.currentTime },
                            set: { player.seek(to: $0) }
                        ),
                        range: 0...max(player.duration, 1),
                        color: .white,
                        height: 10
                    )
                    .padding(.horizontal, 4)

                    Text("\(formatTime(player.currentTime)) / \(formatTime(player.duration))  ·  \(progressPercent) %")
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.7))

                    HStack(spacing: 24) {
                        Button { } label: {
                            Image(systemName: "shuffle")
                        }
                        Button { player.previous() } label: {
                            Image(systemName: "backward.fill").font(.title2)
                        }
                        Button { player.toggle() } label: {
                            Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 42))
                        }
                        Button { player.next() } label: {
                            Image(systemName: "forward.fill").font(.title2)
                        }
                        Button { } label: {
                            Image(systemName: "airplayaudio").font(.title3)
                        }
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.white)

                    HStack(spacing: 10) {
                        Image(systemName: "speaker.fill").font(.caption2)
                        ProgressBar(
                            value: Binding(
                                get: { Double(player.volume) },
                                set: { player.volume = Float($0) }
                            ),
                            range: 0...1,
                            color: .white,
                            height: 10
                        )
                        Image(systemName: "speaker.wave.3.fill").font(.caption2)
                    }
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 4)

                    Button { showSettings = true } label: {
                        HStack {
                            Image(systemName: "speedometer")
                            Text("Скорость воспроизведения")
                            Spacer()
                            Text("\(Int((player.speed * 100).rounded())) %")
                            Image(systemName: "chevron.right").font(.caption)
                        }
                        .font(.subheadline)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                } else {
                    Spacer()
                    Text("Выбери трек в библиотеке")
                        .foregroundStyle(.white.opacity(0.75))
                    Spacer()
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .sheet(isPresented: $showSettings) { SpeedView() }
        .presentationDetents([.medium, .large])
    }
}
