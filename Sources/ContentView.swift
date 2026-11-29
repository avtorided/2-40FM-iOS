import SwiftUI

struct ContentView: View {
    @EnvironmentObject var library: Library
    @EnvironmentObject var player: PlayerEngine
    @State private var showNowPlaying = false
    @State private var tab = 3   // Библиотека — сразу показываем треки

    var body: some View {
        TabView(selection: $tab) {
            ListenNowView()
                .tabItem { Label("Слушайте", systemImage: "sparkles") }
                .tag(0)
            BrowseView()
                .tabItem { Label("Обзор", systemImage: "square.grid.2x2") }
                .tag(1)
            SearchView()
                .tabItem { Label("Поиск", systemImage: "magnifyingglass") }
                .tag(2)
            LibraryView()
                .tabItem { Label("Библиотека", systemImage: "music.note.list") }
                .tag(3)
        }
        .accentColor(.musicRed)
        .onReceive(library.$tracks) { player.setPlaylist($0) }
        .safeAreaInset(edge: .bottom) { miniPlayer }
        .fullScreenCover(isPresented: $showNowPlaying) {
            if player.cardTheme == .android236 {
                AndroidPlayerView()
            } else {
                NowPlayingView()
            }
        }
    }

    private var miniPlayer: some View {
        HStack(spacing: 10) {
            ArtworkView(track: player.current, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(player.current?.title ?? "Ничего не играет")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text("\(Int((player.speed * 100).rounded())) %")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                player.toggle()
            } label: {
                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                    .font(.title3)
            }
            .buttonStyle(.borderless)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.regularMaterial)
        .contentShape(Rectangle())
        .onTapGesture { showNowPlaying = true }
    }
}
