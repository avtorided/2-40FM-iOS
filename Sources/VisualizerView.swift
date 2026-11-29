import SwiftUI

/// Компактный FFT-визуализатор: полосы растут от нижней границы, как в Now Playing.
struct VisualizerView: View {
    let levels: [Float]
    var height: CGFloat = 18

    var body: some View {
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(0..<6, id: \.self) { index in
                Capsule()
                    .fill(Color.white)
                    .frame(width: 3, height: barHeight(index))
            }
        }
        .frame(height: height, alignment: .bottom)
    }

    private func barHeight(_ index: Int) -> CGFloat {
        let level = index < levels.count ? levels[index] : 0.05
        return max(3, min(height, CGFloat(level) * height))
    }
}
