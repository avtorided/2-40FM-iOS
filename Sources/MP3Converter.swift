import Foundation

enum MP3ConversionError: LocalizedError {
    case lameRequired

    var errorDescription: String? {
        "Для M4A → MP3 нужна библиотека LAME (libmp3lame.a или XCFramework). Встроенного MP3-энкодера у iOS нет."
    }
}

/// Каркас конвертера. Реальная реализация появится после подключения LAME.
enum MP3Converter {
    static func convertM4AToMP3(_ source: URL, bitrate: Int) async throws -> URL {
        // TODO: подключить LAME (lame_encode_buffer_interleaved), 44100 Гц, записать ID3v2.3 с тегами и APIC.
        _ = source
        _ = bitrate
        throw MP3ConversionError.lameRequired
    }
}
