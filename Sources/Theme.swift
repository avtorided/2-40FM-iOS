import SwiftUI
import UIKit

extension Color {
    /// Оттенок красного, близкий к акценту музыкальных приложений.
    static let musicRed = Color(red: 0.98, green: 0.14, blue: 0.24)
}

struct ArtworkView: View {
    let track: Track?
    let size: CGFloat

    init(track: Track?, size: CGFloat = 44) {
        self.track = track
        self.size = size
    }

    var body: some View {
        Group {
            if let data = track?.artworkData, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image("ArtworkPlaceholder")
                    .resizable()
                    .scaledToFill()
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.12, style: .continuous))
    }
}

struct ArtworkBackgroundView: View {
    let track: Track?

    var body: some View {
        Group {
            if let data = track?.artworkData, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image("ArtworkPlaceholder")
                    .resizable()
                    .scaledToFill()
            }
        }
        .frame(width: ScreenMetrics.contentWidth, height: ScreenMetrics.contentHeight)
        .clipped()
        .blur(radius: 10)
        .opacity(0.45)
        .allowsHitTesting(false)
    }
}

/// Ч:ММ:СС для треков длиннее часа, иначе М:СС.
func formatTime(_ seconds: TimeInterval) -> String {
    let total = max(0, Int(seconds))
    if total >= 3600 {
        return String(format: "%d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
    }
    return String(format: "%d:%02d", total / 60, total % 60)
}
