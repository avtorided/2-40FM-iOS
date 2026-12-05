import SwiftUI

/// Бегущая строка: стартует у правого края, скорость ~1.38 символа/с.
struct MarqueeText: View {
    let text: String
    let font: Font
    var color: Color = .primary
    var alignment: Alignment = .leading
    /// Размер шрифта только для точного измерения ширины текста.
    var fontSize: CGFloat = 12

    @State private var offset: CGFloat = 0
    @State private var waitTicks = 0
    private let timer = Timer.publish(every: 0.02, on: .main, in: .common).autoconnect()

    private var textWidth: CGFloat {
        NSString(string: text).size(withAttributes: [
            .font: UIFont.systemFont(ofSize: fontSize + 2, weight: .semibold)
        ]).width + 8
    }

    /// 0.25 pt / 0.02 s = 12.5 pt/s ≈ 1.38 символа при 9 pt/символ.
    private var step: CGFloat { 0.25 }

    var body: some View {
        GeometryReader { geo in
            let needsScroll = textWidth > geo.size.width - 2
            Text(text)
                .font(font)
                .foregroundStyle(color)
                .fixedSize()
                .offset(x: offset)
                .frame(width: geo.size.width, alignment: needsScroll ? .leading : alignment)
                .clipped()
                .onAppear { offset = 0; waitTicks = 0 }
                .onChange(of: text) { _ in offset = 0; waitTicks = 0 }
                .onReceive(timer) { _ in
                    guard needsScroll else {
                        offset = 0
                        return
                    }
                    if waitTicks < 40 {
                        waitTicks += 1
                        return
                    }
                    if offset <= -(textWidth + 24) {
                        offset = geo.size.width
                        waitTicks = 0
                    } else {
                        offset -= step
                    }
                }
        }
        .frame(minWidth: 0, maxWidth: .infinity)
        .frame(height: max(24, fontSize + 10))
        .clipped()
    }
}
