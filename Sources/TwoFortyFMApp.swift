import SwiftUI

@main
struct TwoFortyFMApp: App {
    @StateObject private var library = Library()
    @StateObject private var player = PlayerEngine()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(library)
                .environmentObject(player)
        }
    }
}
