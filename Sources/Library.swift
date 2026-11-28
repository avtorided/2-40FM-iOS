import Foundation
import AVFoundation
import UniformTypeIdentifiers

@MainActor
final class Library: ObservableObject {
    @Published private(set) var tracks: [Track] = []
    @Published private(set) var lastScan: Date?

    /// Своя папка приложения. При UIFileSharingEnabled = true она видна в «Файлы» → «Местоположения».
    var documentsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    /// Полное пересканирование: все .mp3 внутри Documents (включая вложенные папки).
    func rescan() async {
        // Папка должна существовать физически, иначе «Файлы» может не показать её в Locations.
        try? FileManager.default.createDirectory(
            at: documentsURL,
            withIntermediateDirectories: true,
            attributes: nil
        )

        let files = collectMP3(in: documentsURL)
        var enriched: [Track] = []
        for track in files {
            enriched.append(await loadMetadata(for: track))
        }
        tracks = enriched
        lastScan = Date()
    }

    /// Запасной путь: добавить mp3 через системный пикер, если папка в «Файлах» не находится.
    func addMP3(from url: URL) async {
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }

        let fm = FileManager.default
        try? fm.createDirectory(at: documentsURL, withIntermediateDirectories: true, attributes: nil)
        let destination = documentsURL.appendingPathComponent(url.lastPathComponent)
        if !fm.fileExists(atPath: destination.path) {
            try? fm.copyItem(at: url, to: destination)
        }
        await rescan()
    }

    private func collectMP3(in root: URL) -> [Track] {
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(
            at: root,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return [] }

        var found: [Track] = []
        for case let url as URL in enumerator {
            guard url.pathExtension.lowercased() == "mp3" else { continue }
            found.append(Track(url: url))
        }
        found.sort { $0.fileName.localizedStandardCompare($1.fileName) == .orderedAscending }
        return found
    }

    private func loadMetadata(for track: Track) async -> Track {
        let asset = AVAsset(url: track.url)
        var result = track
        do {
            let duration = try await asset.load(.duration)
            if duration.isValid, duration.seconds.isFinite {
                result.duration = duration.seconds
            }
            let metadata = try await asset.load(.metadata)
            for item in metadata {
                if item.commonKey == .commonKeyTitle, let value = item.value as? String {
                    result.title = value
                } else if item.commonKey == .commonKeyArtist, let value = item.value as? String {
                    result.artist = value
                }
            }
        } catch {
            // Если метаданные не прочитались — остаётся имя файла.
        }
        return result
    }
}
