import Foundation

/// Обычный (не ObservableObject) контейнер времени: читается рендерером без перерисовки всего SwiftUI-дерева.
final class PlaybackClock {
    var currentTime: TimeInterval = 0
    var playlistRemaining: TimeInterval = 0
    var playlistPercent: Int = 0
}
