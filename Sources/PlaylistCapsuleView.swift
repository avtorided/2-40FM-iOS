import SwiftUI

/// Верхняя капсула: читает «плоские» часы в TimelineView 60 раз в секунду и открывает плейлист по тапу.
struct PlaylistCapsuleView: View {
    @EnvironmentObject var player: PlayerEngine
    @State private var showPlaylist = false

    var body: some View {
        TimelineView(.animation) { _ in
            VStack(spacing: 2) {
                Text("\(player.playlistIndex)/\(player.playlistCount) • \(player.clock.playlistPercent) % • -\(formatTime(player.clock.playlistRemaining))")
                    .font(.caption2.weight(.semibold))
                MarqueeText(
                    text: "Следующий трек: \(player.nextTrackTitle)",
                    font: .caption2,
                    color: .white.opacity(0.8),
                    alignment: .center
                )
                .frame(maxWidth: .infinity)
                .layoutPriority(1)
            }
            .frame(maxWidth: .infinity)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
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
                            MarqueeText(text: track.title, font: .subheadline.weight(.semibold))
                            MarqueeText(text: track.artist ?? "Без исполнителя", font: .caption, color: .secondary)
                        }
                        Spacer()
                        if track == player.current {
                            Image(systemName: "waveform")
                                .foregroundStyle(Color.musicRed)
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
