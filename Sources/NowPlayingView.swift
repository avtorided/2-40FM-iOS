import SwiftUI

struct NowPlayingView: View {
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

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hue: 0.52, saturation: 0.28, brightness: 0.16).opacity(0.85),
                         Color(hue: 0.92, saturation: 0.30, brightness: 0.10).opacity(0.85)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ArtworkBackgroundView(track: player.current)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.down").font(.title3)
                    }
                    .buttonStyle(.borderless)
                    Spacer()
                    Text("2:40 FM v38.1.0.17")
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.8))
                    Spacer()
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape.fill").font(.title3)
                    }
                    .buttonStyle(.borderless)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 16)

                if let track = player.current {
                    PlaylistCapsuleView()
                        .padding(.horizontal, 16)

                    ZStack {
                        ArtworkView(track: track, size: ScreenMetrics.contentWidth)
                        HStack(spacing: 0) {
                            Color.clear
                                .contentShape(Rectangle())
                                .onTapGesture(count: 2) { player.seek(to: player.currentTime - 5) }
                            Color.clear
                                .contentShape(Rectangle())
                                .onTapGesture(count: 2) { player.seek(to: player.currentTime + 5) }
                        }
                    }
                    .frame(width: ScreenMetrics.contentWidth, height: ScreenMetrics.contentWidth)
                    .shadow(radius: 18, y: 8)

                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 8) {
                            MarqueeText(text: track.title, font: .title.bold(), color: .white)
                            MarqueeText(
                                text: track.artist ?? "Без исполнителя",
                                font: .headline,
                                color: .white.opacity(0.75)
                            )
                        }
                        .frame(maxWidth: .infinity)
                        .layoutPriority(1)
                        MetalVisualizerView(state: player.visualizer, height: 20)
                            .frame(width: 40, height: 20, alignment: .center)
                    }
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .padding(.horizontal, 16)

                    Text("\(formatTime(player.duration)) • \(player.audioInfo)")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.8))
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .padding(.horizontal, 16)

                    ProgressBar(
                        value: Binding(get: { player.currentTime }, set: { player.seek(to: $0) }),
                        range: 0...max(player.duration, 1),
                        color: .white,
                        height: 12,
                        loopRange: loopRange
                    )
                    .padding(.horizontal, 16)

                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        Text(formatTime(player.currentTime))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("\(progressPercent) %")
                            .frame(maxWidth: .infinity, alignment: .center)
                        Text("-" + formatTime(max(player.duration - player.currentTime, 0)))
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.8))
                    .padding(.horizontal, 16)
                    .frame(height: 24)

                    HStack(spacing: 12) {
                        Button { } label: { Image(systemName: "shuffle").font(.system(size: 30)) }
                            .frame(width: 56, height: 56)
                        Button { player.previous() } label: { Image(systemName: "backward.fill").font(.system(size: 32)) }
                            .frame(width: 56, height: 56)
                        Button { player.toggle() } label: {
                            Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 44))
                        }
                        .frame(width: 56, height: 56)
                        Button { player.next() } label: { Image(systemName: "forward.fill").font(.system(size: 32)) }
                            .frame(width: 56, height: 56)
                        Button { player.cycleRepeat() } label: {
                            Image(systemName: player.repeatMode == .one ? "repeat.1" : "repeat")
                                .font(.system(size: 30))
                                .opacity(player.repeatMode == .off ? 0.7 : 1)
                        }
                        .frame(width: 56, height: 56)
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 16)
                } else {
                    Spacer()
                    Text("Выбери трек в библиотеке")
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.8))
                    Spacer()
                }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 16)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .sheet(isPresented: $showSettings) { SpeedView() }
    }
}
