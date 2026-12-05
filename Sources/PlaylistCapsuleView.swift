import SwiftUI

/// Верхняя капсула: кольцевой прогресс плейлиста слева, время + следующий трек в центре, счётчик справа.
struct PlaylistCapsuleView: View {
    @EnvironmentObject var player: PlayerEngine
    @State private var showPlaylist = false

    var body: some View {
        TimelineView(.animation) { _ in
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.18), lineWidth: 4)
                    Circle()
                        .trim(from: 0, to: max(0.001, CGFloat(player.clock.playlistPercent) / 100))
                        .stroke(Color.musicRed, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(player.clock.playlistPercent) %")
                        .font(.caption2.weight(.bold))
                        .monospacedDigit()
                }
                .frame(width: 44, height: 44)

                VStack(spacing: 2) {
                    Text("-" + formatTime(player.clock.playlistRemaining))
                        .font(.caption2.weight(.semibold))
                        .monospacedDigit()
                        .frame(maxWidth: .infinity)
                    MarqueeText(
                        text: "Следующий трек: \(player.nextTrackTitle)",
                        font: .caption2,
                        color: .white.opacity(0.8),
                        alignment: .center,
                        fontSize: 10
                    )
                    .frame(maxWidth: .infinity)
                    .layoutPriority(1)
                }
                .frame(width: ScreenMetrics.contentWidth - 120)

                ZStack {
                    Circle().fill(Color.yellow)
                    Text("\(player.playlistIndex)/\(player.playlistCount)")
                        .font(.caption2.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(.black)
                }
                .frame(width: 44, height: 44)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(.white.opacity(0.09), in: Capsule())
            .contentShape(Capsule())
            .onTapGesture { showPlaylist = true }
        }
        .sheet(isPresented: $showPlaylist) { PlaylistView() }
    }
}

struct PlaylistView: View {
    @EnvironmentObject var player: PlayerEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(player.tracks) { track in
                Button {
                    player.play(track)
                    dismiss()
                } label: {
                    HStack(spacing: 12) {
                        ArtworkView(track: track, size: 42)
                        VStack(alignment: .leading, spacing: 2) {
                            MarqueeText(text: track.title, font: .subheadline.weight(.semibold), fontSize: 15)
                            MarqueeText(text: track.artist ?? "Без исполнителя", font: .caption, color: .secondary, fontSize: 12)
                        }
                        Spacer()
                        if track == player.current {
                            Image(systemName: "waveform").foregroundStyle(Color.musicRed)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            .listStyle(.plain)
            .navigationTitle("Плейлист")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
