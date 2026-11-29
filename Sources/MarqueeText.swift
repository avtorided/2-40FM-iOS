import SwiftUI

/// Бегущая строка для длинных названий/исполнителей — без многоточий.
struct MarqueeText: View {
    let text: String
    let font: Font
    var color: Color = .primary
    var alignment: Alignment = .leading

    @State private var offset: CGFloat = 0
    private let timer = Timer.publish(every: 0.03, on: .main, in: .common).autoconnect()

    private var textWidth: CGFloat {
        CGFloat(text.count) * 9
    }

    var body: some View {
        GeometryReader { geo in
            Text(text)
                .font(font)
                .foregroundStyle(color)
                .fixedSize()
                .offset(x: offset)
                .frame(width: geo.size.width, alignment: alignment)
                .clipped()
                .onReceive(timer) { _ in
                    guard textWidth > geo.size.width else {
                        offset = 0
                        return
                    }
                    offset -= 0.8
                    if offset < -(textWidth + 24) {
                        offset = geo.size.width
                    }
                }
        }
        .frame(minWidth: 0, maxWidth: .infinity)
        .frame(height: 30)
        .clipped()
    }
}
