import SwiftUI

struct ContentView: View {
    @EnvironmentObject var library: Library
    @EnvironmentObject var player: PlayerEngine
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            List {
                ForEach(library.tracks) { track in
                    Button {
                        player.play(track)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(track.title).lineLimit(1)
                                if let artist = track.artist {
                                    Text(artist)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                            Spacer()
                            if let duration = track.duration {
                                Text(timeString(duration))
                                    .font(.caption)
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .navigationTitle("2:40 FM")
            .safeAreaInset(edge: .bottom) { miniPlayer }
            .task { await library.rescan() }
            .onChange(of: scenePhase) { phase in
                if phase == .active {
                    Task { await library.rescan() }
                }
            }
        }
    }

    private var miniPlayer: some View {
        VStack(spacing: 10) {
            if let track = player.current {
                HStack {
                    Text(track.title).lineLimit(1)
                    Spacer()
                    Button {
                        player.toggle()
                    } label: {
                        Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.title)
                    }
                    .buttonStyle(.borderless)
                }

                Slider(
                    value: Binding(
                        get: { player.currentTime },
                        set: { player.seek(to: $0) }
                    ),
                    in: 0...max(player.duration, 1)
                )
            }

            HStack(spacing: 8) {
                Text("0.5×").font(.caption)
                Slider(value: $player.speed, in: 0.5...2.0, step: 0.05)
                Text("2×").font(.caption)
            }
        }
        .padding()
        .background(.regularMaterial)
    }

    private func timeString(_ seconds: TimeInterval) -> String {
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
