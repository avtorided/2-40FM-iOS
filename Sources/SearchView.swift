import SwiftUI

struct SearchView: View {
    @EnvironmentObject var library: Library
    @EnvironmentObject var player: PlayerEngine
    @State private var query = ""

    private var results: [Track] {
        guard !query.isEmpty else { return library.tracks }
        return library.tracks.filter {
            $0.title.localizedCaseInsensitiveContains(query) ||
            ($0.artist?.localizedCaseInsensitiveContains(query) ?? false)
        }
    }

    var body: some View {
        NavigationStack {
            List(results) { track in
                Button {
                    player.play(track)
                } label: {
                    HStack(spacing: 12) {
                        ArtworkView(track: track, size: 40)
                        VStack(alignment: .leading) {
                            Text(track.title).lineLimit(1)
                            Text(track.artist ?? "Без исполнителя")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            .listStyle(.plain)
            .navigationTitle("Поиск")
            .searchable(text: $query, prompt: "Название или исполнитель")
        }
    }
}
