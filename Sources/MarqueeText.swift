import SwiftUI

/// Бегущая строка: если текст не помещается, стартует от правого края и уходит влево.
struct MarqueeText: View {
    let text: String
    let font: Font
    var color: Color = .primary
    var alignment: Alignment = .leading

    @State private var offset: CGFloat = 0
    private let timer = Timer.publish(every: 0.02, on: .main, in: .common).autoconnect()

    private var textWidth: CGFloat {
        CGFloat(text.count) * 9
    }

    var body: some View {
        GeometryReader { geo in
            let needsScroll = textWidth > geo.size.width - 4
            Text(text)
                .font(font)
                .foregroundStyle(color)
                .fixedSize()
                .offset(x: offset)
                .frame(width: geo.size.width, alignment: needsScroll ? .leading : alignment)
                .clipped()
                .onAppear { offset = needsScroll ? geo.size.width : 0 }
                .onChange(of: text) { _ in offset = needsScroll ? geo.size.width : 0 }
                .onReceive(timer) { _ in
                    guard needsScroll else {
                        offset = 0
                        return
                    }
                    if offset <= -(textWidth + 24) {
                        offset = geo.size.width
                    } else {
                        offset -= 0.7
                    }
                }
        }
        .frame(minWidth: 0, maxWidth: .infinity)
        .frame(height: 30)
        .clipped()
    }
}
