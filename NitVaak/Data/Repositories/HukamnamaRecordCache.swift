import Foundation

/// Persists every verified Hukamnama the app has ever fetched, keyed by its
/// Amritsar day key, so previously viewed days (including past "today"s)
/// remain available offline and don't require refetching. This is a cache,
/// not a source of truth: a decode failure (corruption, or an older
/// single-record on-disk format) is treated as an empty cache rather than
/// thrown, since the network/verification path can always repopulate it.
final class HukamnamaRecordCache: @unchecked Sendable {
    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(fileURL: URL? = nil) {
        self.fileURL = fileURL ?? FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("verified-hukamnama-history.json")
        encoder = JSONEncoder()
        decoder = JSONDecoder()
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
    }

    func save(_ record: HukamnamaRecord) throws {
        var records = load()
        records[HukamnamaDay.key(for: record.date)] = record
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try encoder.encode(records).write(to: fileURL, options: [.atomic, .completeFileProtectionUnlessOpen])
    }

    func record(for date: Date) -> HukamnamaRecord? {
        load()[HukamnamaDay.key(for: date)]
    }

    func cachedDateKeys() -> Set<String> {
        Set(load().keys)
    }

    private func load() -> [String: HukamnamaRecord] {
        guard FileManager.default.fileExists(atPath: fileURL.path),
              let data = try? Data(contentsOf: fileURL),
              let records = try? decoder.decode([String: HukamnamaRecord].self, from: data) else {
            return [:]
        }
        return records
    }
}
