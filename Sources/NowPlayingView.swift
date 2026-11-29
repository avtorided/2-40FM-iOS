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

            ScrollView {
                VStack(spacing: 16) {
                    HStack {
                        Button { dismiss() } label: {
                            Image(systemName: "chevron.down").font(.title3)
                        }
                        .buttonStyle(.borderless)
                        Spacer()
                        Text("2:40 FM v38.1.0.9")
                            .font(.headline)
                            .foregroundStyle(.white.opacity(0.8))
                        Spacer()
                        Button { showSettings = true } label: {
                            Image(systemName: "gearshape.fill").font(.title3)
                        }
                        .buttonStyle(.borderless)
                    }
                    .foregroundStyle(.white)

                    if let track = player.current {
                        VStack(spacing: 2) {
                            Text("\(player.playlistIndex)/\(player.playlistCount) • \(player.playlistCount > 0 ? player.playlistIndex * 100 / player.playlistCount : 0) % • -\(formatTime(player.playlistRemaining))")
                                .font(.caption2.weight(.semibold))
                            Text("Следующий трек: \(player.nextTrackTitle)")
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.8))
                        }
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(.white.opacity(0.09), in: Capsule())

                        ZStack {
                            ArtworkView(track: track, size: min(380, UIScreen.main.bounds.width - 40))
                            HStack(spacing: 0) {
                                Color.clear
                                    .contentShape(Rectangle())
                                    .onTapGesture(count: 2) { player.seek(to: player.currentTime - 5) }
                                Color.clear
                                    .contentShape(Rectangle())
                                    .onTapGesture(count: 2) { player.seek(to: player.currentTime + 5) }
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .shadow(radius: 22, y: 10)

                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 8) {
                                MarqueeText(text: track.title, font: .title.bold(), color: .white)
                                MarqueeText(
                                    text: track.artist ?? "Без исполнителя",
                                    font: .headline,
                                    color: .white.opacity(0.75)
                                )
                            }
                            Spacer(minLength: 4)
                            VisualizerView(state: player.visualizer, height: 20)
                                .frame(width: 30, height: 20, alignment: .center)
                        }
                        .padding(.horizontal, 4)

                        Text("\(formatTime(player.duration)) • \(player.audioInfo)")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.8))
                            .frame(maxWidth: .infinity)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                        ProgressBar(
                            value: Binding(get: { player.currentTime }, set: { player.seek(to: $0) }),
                            range: 0...max(player.duration, 1),
                            color: .white,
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

                        HStack(spacing: 26) {
                            Button { } label: { Image(systemName: "shuffle") }
                            Button { player.previous() } label: { Image(systemName: "backward.fill").font(.title2) }
                            Button { player.toggle() } label: {
                                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                    .font(.system(size: 46))
                            }
                            Button { player.next() } label: { Image(systemName: "forward.fill").font(.title2) }
                            Button { player.cycleRepeat() } label: {
                                Image(systemName: player.repeatMode == .one ? "repeat.1" : "repeat")
                                    .opacity(player.repeatMode == .off ? 0.7 : 1)
                            }
                        }
                        .buttonStyle(.borderless)
                        .foregroundStyle(.white)
                    } else {
                        Spacer(minLength: 200)
                        Text("Выбери трек в библиотеке")
                            .font(.headline)
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
        }
        .sheet(isPresented: $showSettings) { SpeedView() }
    }
}
