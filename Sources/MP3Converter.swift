import Foundation
import AVFoundation
import UIKit
import LAME

enum MP3ConversionError: LocalizedError {
    case invalidSource
    case lameFailed
    case writeFailed
    case invalidLameOutput(Int)

    var errorDescription: String? {
        switch self {
        case .invalidSource: return "Не удалось прочитать M4A"
        case .lameFailed: return "LAME не смог инициализировать кодировщик"
        case .writeFailed: return "Не удалось записать MP3"
        case .invalidLameOutput(let bytes):
            return "LAME выдал нечитаемый поток (\(bytes) байт)"
        }
    }
}

/// M4A → MP3 через LAME. Теги и обложку пишет **сам LAME** через id3tag_* API —
/// собственноручно собранный ID3-заголовок ломал контейнер (ошибка 2003334207).
enum MP3Converter {
    static let bitrates = [128, 144, 160, 176, 192, 224, 240, 256, 296, 320]

    static func convertM4AToMP3(_ source: URL, bitrate: Int) async throws -> URL {
        let file: AVAudioFile
        do {
            file = try AVAudioFile(forReading: source, commonFormat: .pcmFormatFloat32, interleaved: false)
        } catch {
            throw MP3ConversionError.invalidSource
        }

        guard let outputFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: 44100,
            channels: 2,
            interleaved: true
        ), let converter = AVAudioConverter(from: file.processingFormat, to: outputFormat) else {
            throw MP3ConversionError.lameFailed
        }

        let (title, artist, artwork) = await metadata(of: source)

        guard let lame = lame_init() else { throw MP3ConversionError.lameFailed }

        // Порядок важен: теги задаём до lame_init_params, иначе LAME не вставит ID3v2.
        id3tag_init(lame)
        id3tag_add_v2(lame)
        if let title {
            title.withCString { id3tag_set_title(lame, $0) }
        }
        if let artist {
            artist.withCString { id3tag_set_artist(lame, $0) }
        }
        if let artwork, let jpeg = UIImage(data: artwork)?.jpegData(compressionQuality: 0.9) {
            jpeg.withUnsafeBytes { raw in
                id3tag_set_albumart(lame, raw.baseAddress?.assumingMemoryBound(to: Int8.self), jpeg.count)
            }
        }

        lame_set_in_samplerate(lame, 44100)
        lame_set_out_samplerate(lame, 44100)
        lame_set_num_channels(lame, 2)
        lame_set_brate(lame, Int32(bitrate))
        lame_set_quality(lame, 2)
        lame_init_params(lame)
        defer { lame_close(lame) }

        var mp3 = Data()
        while file.framePosition < file.length {
            let input = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 4096)!
            try file.read(into: input)
            let output = AVAudioPCMBuffer(pcmFormat: outputFormat, frameCapacity: 4096)!
            try converter.convert(to: output, from: input)

            let frames = Int(output.frameLength)
            guard frames > 0, let pcm = output.floatChannelData?[0] else { continue }
            let capacity = frames * 4 + 7200
            let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: capacity)
            let written = lame_encode_buffer_interleaved_ieee_float(
                lame, pcm, Int32(frames), buffer, Int32(capacity)
            )
            if written > 0 { mp3.append(buffer, count: Int(written)) }
            buffer.deallocate()
        }

        let flush = UnsafeMutablePointer<UInt8>.allocate(capacity: 7200)
        let flushed = lame_encode_flush(lame, flush, 7200)
        if flushed > 0 { mp3.append(flush, count: Int(flushed)) }
        flush.deallocate()

        let baseName = [artist, title]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " - ")
        var safeName = baseName.isEmpty ? "converted" : baseName
        safeName = safeName.replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: " -")
        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(safeName).mp3")

        do {
            try mp3.write(to: destination)
            _ = try AVAudioFile(forReading: destination)
        } catch {
            throw MP3ConversionError.invalidLameOutput(mp3.count)
        }
        return destination
    }

    private static func metadata(of url: URL) async -> (String?, String?, Data?) {
        let asset = AVAsset(url: url)
        var title: String?
        var artist: String?
        var artwork: Data?
        do {
            let items = try await asset.load(.metadata)
            for item in items {
                if item.commonKey == .commonKeyTitle, let value = item.value as? String { title = value }
                if item.commonKey == .commonKeyArtist, let value = item.value as? String { artist = value }
                if item.commonKey == .commonKeyArtwork {
                    artwork = item.value as? Data ?? item.dataValue
                }
            }
        } catch {
            // Без тегов останется имя файла.
        }
        return (title, artist, artwork)
    }
}
