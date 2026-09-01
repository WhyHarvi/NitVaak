import Foundation

final class TranslatedVerseWidgetCache {
    private let fileURL: URL?
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(fileURL: URL? = FileManager.default
        .containerURL(forSecurityApplicationGroupIdentifier: SharedConstants.appGroupIdentifier)?
        .appendingPathComponent(SharedConstants.translatedVerseWidgetCacheFilename)) {
        self.fileURL = fileURL
        encoder = JSONEncoder()
        decoder = JSONDecoder()
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
    }

    func write(_ payload: TranslatedVerseWidgetPayload) throws {
        guard payload.content.id != WidgetGurbaniPayload.unavailable.id else {
            throw WidgetContentCacheError.invalidPayload
        }
        guard let fileURL else { throw WidgetContentCacheError.appGroupUnavailable }
        try encoder.encode(payload).write(to: fileURL, options: [.atomic, .completeFileProtectionUnlessOpen])
    }

    func read() throws -> TranslatedVerseWidgetPayload {
        guard let fileURL else { throw WidgetContentCacheError.appGroupUnavailable }
        let payload = try decoder.decode(TranslatedVerseWidgetPayload.self, from: Data(contentsOf: fileURL))
        guard payload.content.id != WidgetGurbaniPayload.unavailable.id else {
            throw WidgetContentCacheError.invalidPayload
        }
        return payload
    }
}
