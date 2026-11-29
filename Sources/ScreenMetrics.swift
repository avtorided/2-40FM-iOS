import UIKit

/// Логическая ширина поддерживаемых iPhone. Не доверяем «новым» экранам вроде iPhone Duo.
enum ScreenMetrics {
    private static let supportedWidths: [CGFloat] = [320, 375, 390, 393, 414, 428, 430]

    static var contentWidth: CGFloat {
        let reported = UIScreen.main.bounds.width
        let closest = supportedWidths.min { abs($0 - reported) < abs($1 - reported) } ?? 390
        return min(max(closest, 320), 430)
    }
}
