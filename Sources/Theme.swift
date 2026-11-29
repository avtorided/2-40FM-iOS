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
                ZStack {
                    LinearGradient(
                        colors: [
                            Color(hue: hue, saturation: 0.78, brightness: 0.95),
                            Color(hue: (hue + 0.12).truncatingRemainder(dividingBy: 1), saturation: 0.85, brightness: 0.62)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Image(systemName: "music.note")
                        .font(.system(size: size * 0.38, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.12, style: .continuous))
    }

    private var hue: Double {
        track?.hue ?? 0.98
    }
}

struct ArtworkBackgroundView: View {
    let track: Track?

    var body: some View {
        Group {
            if let data = track?.blurredArtworkData ?? track?.artworkData, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .opacity(0.4)
                    .scaleEffect(1.2)
            } else if let track {
                LinearGradient(
                    colors: [Color(hue: track.hue, saturation: 0.7, brightness: 0.6),
                             Color(hue: (track.hue + 0.4).truncatingRemainder(dividingBy: 1), saturation: 0.6, brightness: 0.3)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .blur(radius: 30)
                .opacity(0.35)
            } else {
                Color.clear
            }
        }
        .ignoresSafeArea()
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
