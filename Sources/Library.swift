import Foundation
import AVFoundation
import UIKit
import UniformTypeIdentifiers

@MainActor
final class Library: ObservableObject {
    enum SortMode: String, CaseIterable {
        case modificationDate = "По дате изменения"
        case creationDate = "По дате создания"
        case duration = "По длительности"
        case title = "По названию"
    }

    @Published var sortMode: SortMode = .modificationDate {
        didSet { sortTracks() }
    }
    @Published private(set) var tracks: [Track] = []
    @Published private(set) var lastScan: Date?
    @Published var lastError: String?
    private var isScanning = false

    /// Своя папка приложения. При UIFileSharingEnabled = true она видна в «Файлы» → «Местоположения».
    var documentsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    func rescan() async {
        guard !isScanning else { return }
        isScanning = true
        defer { isScanning = false }

        prepareDocumentsFolderIfNeeded()

        let files = collectMP3(in: documentsURL)
        var enriched: [Track] = []
        for track in files {
            enriched.append(await loadMetadata(for: track))
        }
        tracks = enriched
        sortTracks()
        lastScan = Date()
    }

    private func sortTracks() {
        let fm = FileManager.default
        func attribute(_ url: URL, _ key: FileAttributeKey) -> Date? {
            try? fm.attributesOfItem(atPath: url.path)[key] as? Date
        }
        switch sortMode {
        case .modificationDate:
            tracks.sort { (attribute($0.url, .modificationDate) ?? .distantPast) > (attribute($1.url, .modificationDate) ?? .distantPast) }
        case .creationDate:
            tracks.sort { (attribute($0.url, .creationDate) ?? .distantPast) > (attribute($1.url, .creationDate) ?? .distantPast) }
        case .duration:
            tracks.sort { ($0.duration ?? 0) > ($1.duration ?? 0) }
        case .title:
            tracks.sort { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        }
    }

    /// DTS Apple: папка приложения появляется в «Файлах», только если в Documents есть хотя бы один файл.
    private func prepareDocumentsFolderIfNeeded() {
        let fm = FileManager.default
        do {
            try fm.createDirectory(at: documentsURL, withIntermediateDirectories: true, attributes: nil)
            let readme = documentsURL.appendingPathComponent("README.txt")
            if !fm.fileExists(atPath: readme.path) {
                let text = "2:40 FM\n\nПоложите сюда MP3-файлы — они появятся в библиотеке приложения.\nPut MP3 files here — they will appear in the 2:40 FM library.\n"
                try text.write(to: readme, atomically: true, encoding: .utf8)
            }
        } catch {
            lastError = "Не удалось подготовить папку: \(error.localizedDescription)"
        }
    }

    /// Импорт MP3-файлов или целой папки с MP3 из системного пикера.
    func addMP3(from url: URL) async {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }

        do {
            var isDirectory: ObjCBool = false
            FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)

            if isDirectory.boolValue {
                for track in collectMP3(in: url) {
                    try copyToDocuments(track.url)
                }
            } else {
                let ext = url.pathExtension.lowercased()
                guard ext == "mp3" || ext == "m4a" else {
                    lastError = "Нужен MP3/M4A-файл или папка с ними"
                    return
                }
                try copyToDocuments(url)
            }
            await rescan()
        } catch {
            lastError = error.localizedDescription
        }
    }

    @discardableResult
    private func copyToDocuments(_ source: URL, overwrite: Bool = false) throws -> URL {
        let fm = FileManager.default
        try fm.createDirectory(at: documentsURL, withIntermediateDirectories: true, attributes: nil)
        let destination = documentsURL.appendingPathComponent(source.lastPathComponent)
        if fm.fileExists(atPath: destination.path) {
            if overwrite {
                try fm.removeItem(at: destination)
            } else {
                return destination
            }
        }

        do {
            try fm.copyItem(at: source, to: destination)
        } catch {
            // Некоторые провайдеры «Файлов» не дают copyItem — читаем через Data и пишем заново.
            let data = try Data(contentsOf: source)
            try data.write(to: destination, options: .atomic)
        }
        return destination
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
            guard ["mp3", "m4a"].contains(url.pathExtension.lowercased()) else { continue }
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
                } else if item.commonKey == .commonKeyArtwork {
                    var image: UIImage?
                    if let data = item.value as? Data {
                        result.artworkData = data
                        image = UIImage(data: data)
                    } else if let uiImage = item.value as? UIImage {
                        image = uiImage
                        result.artworkData = uiImage.pngData()
                    } else if let data = item.dataValue {
                        result.artworkData = data
                        image = UIImage(data: data)
                    }
                    // Размытие считается лениво только для текущего трека (в PlayerEngine),
                    // чтобы не держать в памяти PNG на каждую песню библиотеки.
                    _ = image
                }
            }
        } catch {
            // Имя файла остаётся запасным заголовком.
        }
        return result
    }
}
