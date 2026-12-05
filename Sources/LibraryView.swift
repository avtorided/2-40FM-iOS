import SwiftUI

struct LibraryView: View {
    @EnvironmentObject var library: Library
    @EnvironmentObject var player: PlayerEngine
    @Environment(\.scenePhase) private var scenePhase
    @State private var showImporter = false
    @State private var filter = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Picker("Раздел", selection: $filter) {
                        Text("Все").tag(0)
                        Text("Композиции").tag(1)
                    }
                    .pickerStyle(.segmented)

                    if library.tracks.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "music.note.list")
                                .font(.system(size: 44))
                                .foregroundStyle(.secondary)
                            Text("В папке 2:40 FM пока нет mp3")
                                .font(.headline)
                            Text("Файлы → Обзор → Местоположения → 2:40 FM. Или нажми «+» и выбери файлы/папку.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 60)
                    } else {
                        Text("Недавно добавленные")
                            .font(.title3.bold())
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(Array(library.tracks.prefix(10))) { track in
                                    Button { player.play(track) } label: {
                                        VStack(alignment: .leading, spacing: 6) {
                                            ArtworkView(track: track, size: 110)
                                            MarqueeText(text: track.title, font: .caption.weight(.semibold), fontSize: 12)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Text("Композиции")
                            .font(.title3.bold())

                        LazyVStack(spacing: 0) {
                            ForEach(library.tracks) { track in
                                Button { player.play(track) } label: {
                                    HStack(spacing: 12) {
                                        ArtworkView(track: track, size: 46)
                                        VStack(alignment: .leading, spacing: 0) {
                                            MarqueeText(text: track.title, font: .body.weight(.semibold), fontSize: 17)
                                            MarqueeText(
                                                text: track.artist ?? "Без исполнителя",
                                                font: .caption,
                                                color: .secondary,
                                                fontSize: 12
                                            )
                                        }
                                        Spacer(minLength: 6)
                                        if let duration = track.duration {
                                            Text(formatTime(duration))
                                                .font(.caption)
                                                .monospacedDigit()
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    .padding(.vertical, 8)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                Divider().padding(.leading, 58)
                            }
                        }
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
                .padding()
            }
            .navigationTitle("Библиотека")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        ForEach(Library.SortMode.allCases, id: \.self) { mode in
                            Button {
                                library.sortMode = mode
                            } label: {
                                Label(mode.rawValue, systemImage: library.sortMode == mode ? "checkmark" : "")
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showImporter = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showImporter) {
                DocumentPicker(isPresented: $showImporter) { urls in
                    Task {
                        for url in urls { await library.addMP3(from: url) }
                    }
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
