import XCTest
@testable import NitVaak

final class TranslatedVerseWidgetCacheTests: XCTestCase {
    func testPayloadRoundTrips() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        let cache = TranslatedVerseWidgetCache(fileURL: url)
        let payload = TranslatedVerseWidgetPayload(
            generatedAt: Date(timeIntervalSince1970: 1_788_225_300),
            content: WidgetGurbaniPayload(id: "banidb-mool-mantar", gurmukhi: "ੴ ਸਤਿ ਨਾਮੁ", ang: 1, sourceLabel: "Sri Guru Granth Sahib Ji"),
            punjabiMeaning: "ਅਕਾਲ ਪੁਰਖ ਇੱਕ ਹੈ।",
            englishMeaning: "One Universal Creator God."
        )

        try cache.write(payload)

        let decoded = try cache.read()
        XCTAssertEqual(decoded.content, payload.content)
        XCTAssertEqual(decoded.punjabiMeaning, payload.punjabiMeaning)
        XCTAssertEqual(decoded.englishMeaning, payload.englishMeaning)
        XCTAssertEqual(decoded.generatedAt.timeIntervalSince1970, payload.generatedAt.timeIntervalSince1970, accuracy: 0.001)
    }

    func testUnavailablePayloadIsRejected() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let cache = TranslatedVerseWidgetCache(fileURL: url)
        let payload = TranslatedVerseWidgetPayload(
            generatedAt: .now,
            content: .unavailable,
            punjabiMeaning: nil,
            englishMeaning: nil
        )
        XCTAssertThrowsError(try cache.write(payload))
    }
}
