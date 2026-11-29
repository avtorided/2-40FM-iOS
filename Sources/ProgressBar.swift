import SwiftUI

/// Ползунок без «капсул»: прямая дорожка с увеличенной высотой и drag-управлением.
struct ProgressBar: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    var color: Color = .musicRed
    var height: CGFloat = 10
    var loopRange: ClosedRange<Double>? = nil

    var body: some View {
        GeometryReader { geo in
            let span = range.upperBound - range.lowerBound
            let fraction = span > 0 ? min(max((value - range.lowerBound) / span, 0), 1) : 0
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: height / 2)
                    .fill(Color.white.opacity(0.22))
                RoundedRectangle(cornerRadius: height / 2)
                    .fill(color)
                    .frame(width: geo.size.width * CGFloat(fraction))
                if let loopRange {
                    let lower = min(max((loopRange.lowerBound - range.lowerBound) / span, 0), 1)
                    let upper = min(max((loopRange.upperBound - range.lowerBound) / span, 0), 1)
                    RoundedRectangle(cornerRadius: height / 2)
                        .fill(Color.blue)
                        .frame(width: geo.size.width * CGFloat(max(0, upper - lower)))
                        .offset(x: geo.size.width * CGFloat(lower))
                }
            }
            .frame(height: height)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        let part = min(max(gesture.location.x / max(geo.size.width, 1), 0), 1)
                        value = range.lowerBound + part * span
                    }
            )
        }
        .frame(height: height)
    }
}
