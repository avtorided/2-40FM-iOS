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
            return "LAME выдал нечитаемый поток (\(bytes) байт) — проверь частоту/каналы"
        }
    }
}

/// Конвертация M4A → MP3 через LAME: 44.1 кГц, CBR из заданного списка, ID3v2.3 с тегами и обложкой.
enum MP3Converter {
    static let bitrates = [128, 144, 160, 176, 192, 224, 240, 256, 296, 320]

    /// LAME (MPEG-1 Layer III) понимает только стандартные значения CBR.
    private static let validBitrates = [32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320]

    private static func nearestBitrate(_ requested: Int) -> Int32 {
        Int32(validBitrates.min { abs($0 - requested) < abs($1 - requested) } ?? 192)
    }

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

        guard let lame = lame_init() else { throw MP3ConversionError.lameFailed }
        // Мы сами пишем ID3v2.3 — отключаем автоматический тег LAME, чтобы не было двух заголовков.
        lame_set_write_id3tag_automatic(lame, 0)
        lame_set_in_samplerate(lame, 44100)
        lame_set_out_samplerate(lame, 44100)
        lame_set_num_channels(lame, 2)
        lame_set_brate(lame, Self.nearestBitrate(bitrate))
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

        let (title, artist, artwork) = await metadata(of: source)
        let baseName = [artist, title]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " - ")
        var safeName = baseName.isEmpty ? "converted" : baseName
        safeName = safeName.replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: " -")
        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(safeName).mp3")

        // 1) Проверяем «сырой» поток LAME отдельно от ID3.
        do {
            try mp3.write(to: destination)
            _ = try AVAudioFile(forReading: destination)
        } catch {
            throw MP3ConversionError.invalidLameOutput(mp3.count)
        }

        // 2) Пишем ID3; если Core Audio не примет тегированный файл — откатываемся к чистому MP3.
        let tagged = addID3(to: mp3, title: title, artist: artist, artwork: artwork)
        do {
            try tagged.write(to: destination)
            _ = try AVAudioFile(forReading: destination)
        } catch {
            try? mp3.write(to: destination)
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
            // Без тегов — имя файла останется названием.
        }
        return (title, artist, artwork)
    }

    private static func synchsafe(_ value: Int) -> [UInt8] {
        [
            UInt8((value >> 21) & 0x7F),
            UInt8((value >> 14) & 0x7F),
            UInt8((value >> 7) & 0x7F),
            UInt8(value & 0x7F)
        ]
    }

    private static func frame(_ id: String, payload: Data) -> Data {
        var result = Data(id.utf8)
        let size = UInt32(payload.count).bigEndian
        result.append(contentsOf: withUnsafeBytes(of: size) { Array($0) })
        result.append(contentsOf: [0, 0])
        result.append(payload)
        return result
    }

    private static func addID3(to mp3: Data, title: String?, artist: String?, artwork: Data?) -> Data {
        var frames = Data()
        if let title {
            var payload = Data([0])
            payload.append(Data(title.utf8))
            frames.append(frame("TIT2", payload: payload))
        }
        if let artist {
            var payload = Data([0])
            payload.append(Data(artist.utf8))
            frames.append(frame("TPE1", payload: payload))
        }
        if let artwork {
            var payload = Data([0])
            payload.append(Data("image/jpeg\0".utf8))
            payload.append(3)   // front cover
            payload.append(0)   // description terminator
            payload.append(artwork)
            frames.append(frame("APIC", payload: payload))
        }
        guard !frames.isEmpty else { return mp3 }

        var header = Data("ID3".utf8)
        header.append(contentsOf: [3, 0])
        header.append(contentsOf: synchsafe(frames.count))
        var result = header
        result.append(frames)
        result.append(mp3)
        return result
    }
}
