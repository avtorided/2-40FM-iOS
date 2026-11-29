import Foundation
import AVFoundation

struct Track: Identifiable, Hashable {
    let id = UUID()
    let url: URL
    let fileName: String

    var title: String
    var artist: String?
    var duration: TimeInterval?
    var artworkData: Data?
    var blurredArtworkData: Data?

    init(url: URL) {
        self.url = url
        self.fileName = url.deletingPathExtension().lastPathComponent
        self.title = self.fileName
    }

    /// Детерминированный оттенок для заглушки обложки — чтобы каждый трек выглядел одинаково при перезапуске.
    var hue: Double {
        let hash = fileName.unicodeScalars.reduce(0) { ($0 &* 31) &+ Int($1.value) }
        return Double(abs(hash % 360)) / 360.0
    }

    static func == (lhs: Track, rhs: Track) -> Bool { lhs.url == rhs.url }

    func hash(into hasher: inout Hasher) {
        hasher.combine(url)
    }
}
