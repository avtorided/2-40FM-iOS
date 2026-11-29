import SwiftUI

/// Тема «Android 2.3.6» — лейаут по приложенному скриншоту.
struct AndroidPlayerView: View {
    @EnvironmentObject var player: PlayerEngine
    @Environment(\.dismiss) private var dismiss
    @State private var showSettings = false

    private var progressPercent: Int {
        guard player.duration > 0 else { return 0 }
        return Int((player.currentTime / player.duration) * 100)
    }

    private var repeatIcon: String {
        player.repeatMode == .one ? "repeat.1" : "repeat"
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hue: 0.33, saturation: 0.10, brightness: 0.16),
                         Color(hue: 0.33, saturation: 0.08, brightness: 0.08)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 14) {
                    HStack {
                        Button { dismiss() } label: { Image(systemName: "chevron.down") }
                        .buttonStyle(.borderless)
                        Spacer()
                        Text("2:40 FM v38.1.0.8")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.6))
                        Spacer()
                        Button { showSettings = true } label: { Image(systemName: "gearshape.fill") }
                        .buttonStyle(.borderless)
                    }
                    .foregroundStyle(.white)

                    if let track = player.current {
                        ZStack {
                            ArtworkView(track: track, size: min(360, UIScreen.main.bounds.width - 40))
                            Circle()
                                .fill(Color.black.opacity(0.25))
                                .frame(width: 150, height: 150)
                            Circle()
                                .fill(Color.black.opacity(0.55))
                                .frame(width: 46, height: 46)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)

                        HStack(spacing: 46) {
                            Button { } label: { Image(systemName: "list.bullet") }
                            Button { player.cycleRepeat() } label: { Image(systemName: repeatIcon) }
                            Button { } label: { Image(systemName: "shuffle") }
                        }
                        .font(.title3)
                        .foregroundStyle(.white.opacity(0.85))

                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Image(systemName: "music.note").foregroundStyle(.green)
                                MarqueeText(text: track.title, font: .headline.weight(.semibold), color: .white)
                            }
                            HStack(spacing: 8) {
                                Image(systemName: "mic.fill").foregroundStyle(.green)
                                MarqueeText(text: track.artist ?? "Unknown artist", font: .subheadline, color: .white.opacity(0.8))
                            }
                            HStack(spacing: 8) {
                                Image(systemName: "music.note").foregroundStyle(.green)
                                Text(track.url.pathExtension.uppercased())
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.8))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 12)

                        HStack(spacing: 40) {
                            Button { player.previous() } label: { Image(systemName: "backward.fill").font(.title2) }
                            Button { player.toggle() } label: {
                                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                    .font(.system(size: 42))
                            }
                            Button { player.next() } label: { Image(systemName: "forward.fill").font(.title2) }
                        }
                        .buttonStyle(.borderless)
                        .foregroundStyle(.white)
                        .padding(.vertical, 6)

                        ProgressBar(
                            value: Binding(get: { player.currentTime }, set: { player.seek(to: $0) }),
                            range: 0...max(player.duration, 1),
                            color: .yellow,
                            height: 12
                        )
                        .padding(.horizontal, 4)

                        HStack {
                            Text(formatTime(player.currentTime))
                            Spacer()
                            Text("\(progressPercent) %")
                            Spacer()
                            Text("-" + formatTime(max(player.duration - player.currentTime, 0)))
                        }
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.8))
                    } else {
                        Spacer(minLength: 200)
                        Text("Выбери трек в библиотеке")
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
        }
        .sheet(isPresented: $showSettings) { SpeedView() }
    }
}
