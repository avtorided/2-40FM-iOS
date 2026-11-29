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
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.down")
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.borderless)
                    Spacer()
                    Text("2:40 FM v38.1.0.7")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    Image(systemName: "chevron.down").opacity(0)
                }
                .padding(.horizontal, 4)

                if let track = player.current {
                    ZStack {
                        ArtworkView(track: track, size: min(330, UIScreen.main.bounds.width - 56))
                        HStack(spacing: 0) {
                            Color.clear
                                .contentShape(Rectangle())
                                .onTapGesture(count: 2) { player.seek(to: player.currentTime - 5) }
                            Color.clear
                                .contentShape(Rectangle())
                                .onTapGesture(count: 2) { player.seek(to: player.currentTime + 5) }
                        }
                    }
                    .shadow(radius: 20, y: 10)

                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 0) {
                            MarqueeText(text: track.title, font: .title3.bold(), color: .white)
                            MarqueeText(
                                text: track.artist ?? "Без исполнителя",
                                font: .subheadline,
                                color: .white.opacity(0.7)
                            )
                        }
                        Spacer(minLength: 4)
                        VisualizerView(levels: player.levels, height: 18)
                            .frame(width: 30, height: 18, alignment: .bottom)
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

                    HStack {
                        Text(formatTime(player.currentTime))
                        Spacer()
                        Text("\(progressPercent) %")
                        Spacer()
                        Text("-" + formatTime(max(player.duration - player.currentTime, 0)))
                    }
                    .font(.caption2)
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.75))

                    HStack(spacing: 24) {
                        Button { } label: { Image(systemName: "shuffle") }
                        Button { player.previous() } label: { Image(systemName: "backward.fill").font(.title2) }
                        Button { player.toggle() } label: {
                            Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 42))
                        }
                        Button { player.next() } label: { Image(systemName: "forward.fill").font(.title2) }
                        Button { } label: { Image(systemName: "airplayaudio").font(.title3) }
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.white)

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
        .presentationDetents([.medium])
    }
}
