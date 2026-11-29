import SwiftUI

/// FFT-визуализатор: нулевая точка по центру, столбик растёт симметрично вверх и вниз.
struct VisualizerView: View {
    @ObservedObject var state: VisualizerState
    var height: CGFloat = 18

    var body: some View {
        HStack(alignment: .center, spacing: 2) {
            ForEach(0..<6, id: \.self) { index in
                Capsule()
                    .fill(Color.white)
                    .frame(width: 3, height: barHeight(index))
            }
        }
        .frame(height: height, alignment: .center)
    }

    private func barHeight(_ index: Int) -> CGFloat {
        let levels = state.levels
        let level = index < levels.count ? levels[index] : 0.05
        return max(3, min(height, CGFloat(level) * height))
    }
}
