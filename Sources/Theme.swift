import SwiftUI

extension Color {
    /// Оттенок красного, близкий к акценту Apple Music.
    static let musicRed = Color(red: 0.98, green: 0.14, blue: 0.24)
}

struct ArtworkView: View {
    let hue: Double
    let size: CGFloat

    init(track: Track?, size: CGFloat = 44) {
        self.hue = track?.hue ?? 0.98
        self.size = size
    }

    var body: some View {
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
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.12, style: .continuous))
    }
}

func formatTime(_ seconds: TimeInterval) -> String {
    let total = max(0, Int(seconds))
    return String(format: "%d:%02d", total / 60, total % 60)
}
