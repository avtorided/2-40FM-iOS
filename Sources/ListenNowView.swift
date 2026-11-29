import SwiftUI

struct ListenNowView: View {
    @EnvironmentObject var library: Library
    @EnvironmentObject var player: PlayerEngine

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Сейчас играет")
                        .font(.title2.bold())
                    if let track = player.current {
                        HStack(spacing: 14) {
                            ArtworkView(track: track, size: 72)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(track.title).font(.headline)
                                Text(track.artist ?? "Без исполнителя")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text("Скорость \(Int((player.speed * 100).rounded())) %")
                                    .font(.caption)
                                    .foregroundStyle(Color.musicRed)
                            }
                            Spacer()
                        }
                        .padding()
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    } else {
                        Text("Выбери трек в «Библиотеке»")
                            .foregroundStyle(.secondary)
                    }

                    if !library.tracks.isEmpty {
                        Text("Недавно добавленные")
                            .font(.title3.bold())
                        ScrollView(.horizontal) {
                            HStack(spacing: 14) {
                                ForEach(Array(library.tracks.prefix(8))) { track in
                                    Button {
                                        player.play(track)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 6) {
                                            ArtworkView(track: track, size: 120)
                                            Text(track.title)
                                                .font(.caption)
                                                .lineLimit(1)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Слушайте")
        }
    }
}
