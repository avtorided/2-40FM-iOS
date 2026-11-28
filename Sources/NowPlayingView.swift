import SwiftUI

struct NowPlayingView: View {
    @EnvironmentObject var player: PlayerEngine
    @Environment(\.dismiss) private var dismiss
    @State private var showSpeed = false

    var body: some View {
        VStack(spacing: 22) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.down").font(.title3)
                }
                Spacer()
                Text("Сейчас играет").font(.footnote.weight(.semibold))
                Spacer()
                Image(systemName: "ellipsis").opacity(0)
            }
            .padding(.horizontal)

            if let track = player.current {
                ArtworkView(track: track, size: min(280, UIScreen.main.bounds.width - 64))
                    .shadow(radius: 20, y: 10)

                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(track.title)
                            .font(.title2.bold())
                            .lineLimit(1)
                        Text(track.artist ?? "Без исполнителя")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(.horizontal)

                VStack(spacing: 4) {
                    Slider(
                        value: Binding(
                            get: { player.currentTime },
                            set: { player.seek(to: $0) }
                        ),
                        in: 0...max(player.duration, 1)
                    )
                    HStack {
                        Text(formatTime(player.currentTime))
                        Spacer()
                        Text("-" + formatTime(max(player.duration - player.currentTime, 0)))
                    }
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                }
                .padding(.horizontal)

                HStack(spacing: 28) {
                    Button { } label: {
                        Image(systemName: "shuffle").foregroundStyle(.secondary)
                    }
                    Button { player.skip(-15) } label: {
                        Image(systemName: "gobackward.15").font(.title2)
                    }
                    Button { player.toggle() } label: {
                        Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 58))
                            .foregroundStyle(Color.musicRed)
                    }
                    Button { player.skip(15) } label: {
                        Image(systemName: "goforward.15").font(.title2)
                    }
                    Button { } label: {
                        Image(systemName: "repeat").foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.borderless)

                Button { showSpeed = true } label: {
                    HStack {
                        Image(systemName: "speedometer.circle")
                        Text("Скорость воспроизведения")
                        Spacer()
                        Text(String(format: "%.2f×", player.speed))
                            .foregroundStyle(Color.musicRed)
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.horizontal)
            } else {
                Spacer()
                Text("Выбери трек в библиотеке").foregroundStyle(.secondary)
                Spacer()
            }
        }
        .padding(.bottom)
        .sheet(isPresented: $showSpeed) { SpeedView() }
        .presentationDetents([.large])
    }
}
