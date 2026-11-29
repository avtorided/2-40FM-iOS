import SwiftUI
import Combine

/// Небольшой декоративный визуализатор в стиле Now Playing.
struct VisualizerView: View {
    let isPlaying: Bool
    @State private var phase = 0

    private let timer = Timer.publish(every: 0.14, on: .main, in: .common).autoconnect()
    private let base: [CGFloat] = [0.45, 0.85, 0.55, 1.0, 0.65, 0.8]

    var body: some View {
        HStack(alignment: .bottom, spacing: 3) {
            ForEach(0..<6, id: \.self) { index in
                Capsule()
                    .fill(Color.musicRed)
                    .frame(width: 4, height: height(for: index))
            }
        }
        .frame(width: 42, height: 26, alignment: .bottom)
        .onReceive(timer) { _ in
            if isPlaying { phase += 1 }
        }
    }

    private func height(for index: Int) -> CGFloat {
        guard isPlaying else { return 4 }
        let wave = abs(sin(Double(phase + index * 2) * 0.55))
        return 4 + base[index % base.count] * (6 + wave * 16)
    }
}
