import SwiftUI

/// Визуализатор по реальному RMS сигнала (уровни приходят из PlayerEngine).
struct VisualizerView: View {
    let levels: [Float]
    var height: CGFloat = 30

    var body: some View {
        HStack(alignment: .bottom, spacing: 4) {
            ForEach(0..<6, id: \.self) { index in
                Capsule()
                    .fill(Color.musicRed)
                    .frame(width: 5, height: barHeight(index))
            }
        }
        .frame(height: height, alignment: .bottom)
    }

    private func barHeight(_ index: Int) -> CGFloat {
        let level = index < levels.count ? levels[index] : 0.05
        return max(4, CGFloat(level) * height)
    }
}
