import Foundation
import AVFoundation

struct Track: Identifiable, Hashable {
    let id = UUID()
    let url: URL
    let fileName: String

    var title: String
    var artist: String?
    var duration: TimeInterval?

    init(url: URL) {
        self.url = url
        self.fileName = url.deletingPathExtension().lastPathComponent
        self.title = self.fileName
    }

    // Считаем трек одним и тем же, если совпадает путь к файлу.
    static func == (lhs: Track, rhs: Track) -> Bool { lhs.url == rhs.url }

    func hash(into hasher: inout Hasher) {
        hasher.combine(url)
    }
}
