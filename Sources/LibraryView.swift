import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @EnvironmentObject var library: Library
    @EnvironmentObject var player: PlayerEngine
    @State private var showImporter = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            Group {
                if library.tracks.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "music.note.list")
                            .font(.system(size: 44))
                            .foregroundStyle(.secondary)
                        Text("В папке 2:40 FM пока нет mp3")
                            .font(.headline)
                        Text("Открой «Файлы» → «Обзор» → «Местоположения» → 2:40 FM и положи туда треки. Либо нажми «Добавить».")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                } else {
                    List {
                        ForEach(Array(library.tracks.enumerated()), id: \.element.id) { index, track in
                            Button {
                                player.play(track)
                            } label: {
                                HStack(spacing: 12) {
                                    Text("\(index + 1)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .frame(width: 18, alignment: .trailing)
                                    ArtworkView(track: track, size: 44)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(track.title)
                                            .lineLimit(1)
                                        if let artist = track.artist {
                                            Text(artist)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }
                                    }
                                    Spacer()
                                    if let duration = track.duration {
                                        Text(formatTime(duration))
                                            .font(.caption)
                                            .monospacedDigit()
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .contentShape(Rectangle())
                            .buttonStyle(.plain)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Библиотека")
            .toolbar {
                Button {
                    showImporter = true
                } label: {
                    Image(systemName: "plus")
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [UTType.mp3, UTType.folder],
                allowsMultipleSelection: true
            ) { result in
                switch result {
                case .success(let urls):
                    Task {
                        for url in urls { await library.addMP3(from: url) }
                    }
                case .failure(let error):
                    library.lastError = "Импорт: \(error.localizedDescription)"
                }
            }
            .task { await library.rescan() }
            .onChange(of: scenePhase) { phase in
                if phase == .active { Task { await library.rescan() } }
            }
            .alert(
                "Ошибка",
                isPresented: Binding(
                    get: { library.lastError != nil || player.lastError != nil },
                    set: { if !$0 { library.lastError = nil; player.lastError = nil } }
                )
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(library.lastError ?? player.lastError ?? "")
            }
        }
    }
}
