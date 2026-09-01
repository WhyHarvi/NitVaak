import Foundation

enum WidgetContentCacheError: LocalizedError {
    case appGroupUnavailable
    case invalidPayload

    var errorDescription: String? {
        switch self {
        case .appGroupUnavailable: "The NitVaak App Group container is unavailable."
        case .invalidPayload: "The widget timeline cache is invalid."
        }
    }
}

final class WidgetContentCache {
    private let fileURL: URL?
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(fileURL: URL? = FileManager.default
        .containerURL(forSecurityApplicationGroupIdentifier: SharedConstants.appGroupIdentifier)?
        .appendingPathComponent(SharedConstants.widgetCacheFilename)) {
        self.fileURL = fileURL
        encoder = JSONEncoder()
        decoder = JSONDecoder()
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
    }

    func write(_ payload: WidgetTimelinePayload) throws {
        guard !payload.entries.isEmpty else { throw WidgetContentCacheError.invalidPayload }
        guard let fileURL else { throw WidgetContentCacheError.appGroupUnavailable }
        let data = try encoder.encode(payload)
        try data.write(to: fileURL, options: [.atomic, .completeFileProtectionUnlessOpen])
    }

    func read() throws -> WidgetTimelinePayload {
        guard let fileURL else { throw WidgetContentCacheError.appGroupUnavailable }
        let payload = try decoder.decode(WidgetTimelinePayload.self, from: Data(contentsOf: fileURL))
        guard !payload.entries.isEmpty else { throw WidgetContentCacheError.invalidPayload }
        return payload
    }
}

