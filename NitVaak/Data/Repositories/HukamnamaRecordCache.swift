import Foundation

final class HukamnamaRecordCache: @unchecked Sendable {
    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(fileURL: URL? = nil) {
        self.fileURL = fileURL ?? FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("verified-hukamnama.json")
        encoder = JSONEncoder()
        decoder = JSONDecoder()
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
    }

    func save(_ record: HukamnamaRecord) throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try encoder.encode(record).write(to: fileURL, options: [.atomic, .completeFileProtectionUnlessOpen])
    }

    func record(for date: Date) throws -> HukamnamaRecord? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        let record = try decoder.decode(HukamnamaRecord.self, from: Data(contentsOf: fileURL))
        return HukamnamaDay.key(for: record.date) == HukamnamaDay.key(for: date) ? record : nil
    }
}
