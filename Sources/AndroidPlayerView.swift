import SwiftUI

/// Тема «Android 2.3.6» — лейаут по приложенному скриншоту.
struct AndroidPlayerView: View {
    @EnvironmentObject var player: PlayerEngine
    @Environment(\.dismiss) private var dismiss
    @State private var showSettings = false

    private var loopRange: ClosedRange<Double>? {
        guard let a = player.loopA, let b = player.loopB, b > a else { return nil }
        return a...b
    }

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
                colors: [Color(hue: 0.33, saturation: 0.10, brightness: 0.17),
                         Color(hue: 0.33, saturation: 0.08, brightness: 0.07)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 16) {
                    HStack {
                        Button { dismiss() } label: { Image(systemName: "chevron.down") }
                        .buttonStyle(.borderless)
                        Spacer()
                        Text("2:40 FM v38.1.0.21")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.6))
                        Spacer()
                        Button { showSettings = true } label: { Image(systemName: "gearshape.fill") }
                        .buttonStyle(.borderless)
                    }
                    .foregroundStyle(.white)

                    if let track = player.current {
                        PlaylistCapsuleView()

                        ZStack {
                            ArtworkView(track: track, size: min(320, ScreenMetrics.contentWidth - 48))
                            Circle()
                                .fill(Color.black.opacity(0.22))
                                .frame(width: 60, height: 60)
                            Circle()
                                .fill(Color.gray.opacity(0.4))
                                .frame(width: 18, height: 18)
                        }
                        .frame(maxWidth: .infinity)

                        HStack(spacing: 44) {
                            Button { } label: { Image(systemName: "list.bullet") }
                            Button { player.cycleRepeat() } label: { Image(systemName: repeatIcon) }
                            Button { } label: { Image(systemName: "shuffle") }
                        }
                        .font(.title3)
                        .foregroundStyle(.white.opacity(0.9))

                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: 8) {
                                    Image(systemName: "music.note").foregroundStyle(.green)
                                    MarqueeText(text: track.title, font: .headline.weight(.semibold), color: .white)
                                }
                                HStack(spacing: 8) {
                                    Image(systemName: "mic.fill").foregroundStyle(.green)
                                    MarqueeText(text: track.artist ?? "Unknown artist", font: .subheadline, color: .white.opacity(0.85))
                                }
                                HStack(spacing: 8) {
                                    Image(systemName: "music.note").foregroundStyle(.green)
                                    Text(track.url.pathExtension.uppercased())
                                        .font(.subheadline)
                                        .foregroundStyle(.white.opacity(0.85))
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .layoutPriority(1)
                            Spacer()
                            GeometryReader { geo in
                                ZStack(alignment: .bottom) {
                                    RoundedRectangle(cornerRadius: 4).fill(Color.white.opacity(0.2))
                                    RoundedRectangle(cornerRadius: 4).fill(Color.green)
                                        .frame(height: geo.size.height * CGFloat(player.volume))
                                }
                                .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                                    player.volume = Float(min(max(1 - value.location.y / geo.size.height, 0), 1))
                                })
                            }
                            .frame(width: 8, height: 80)
                        }
                        .padding(.horizontal, 12)

                        HStack(spacing: 42) {
                            Button { player.previous() } label: { Image(systemName: "backward.fill").font(.title2) }
                            Button { player.toggle() } label: {
                                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                    .font(.system(size: 44))
                            }
                            Button { player.next() } label: { Image(systemName: "forward.fill").font(.title2) }
                        }
                        .buttonStyle(.borderless)
                        .foregroundStyle(.white)

                        HStack {
                            Text(formatTime(player.currentTime))
                            Spacer()
                            Text("\(progressPercent) %")
                            Spacer()
                            Text("-" + formatTime(max(player.duration - player.currentTime, 0)))
                        }
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.85))

                        ProgressBar(
                            value: Binding(get: { player.currentTime }, set: { player.seek(to: $0) }),
                            range: 0...max(player.duration, 1),
                            color: .yellow,
                            height: 12,
                            loopRange: loopRange
                        )
                        .padding(.horizontal, 4)
                    } else {
                        Spacer(minLength: 200)
                        Text("Выбери трек в библиотеке")
                            .foregroundStyle(.white.opacity(0.85))
                    }
                }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .padding(.top, 16)
        }
        .sheet(isPresented: $showSettings) { SpeedView() }
    }
}
