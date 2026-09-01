import XCTest
@testable import NitVaak

final class HukamnamaWidgetCacheTests: XCTestCase {
    func testVerifiedPayloadRoundTrips() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        let cache = HukamnamaWidgetCache(fileURL: url)
        let payload = HukamnamaWidgetPayload(
            generatedAt: Date(timeIntervalSince1970: 1_788_225_300),
            dateKey: "2026-08-31",
            content: WidgetGurbaniPayload(id: "7J3", gurmukhi: "ਸਤਿਗੁਰ", ang: 690, sourceLabel: "SGPC"),
            sourceURL: try XCTUnwrap(URL(string: "https://sgpc.net/31-aug-2026/")),
            punjabiExplanation: "ਇਹ ਪੰਜਾਬੀ ਵਿਆਖਿਆ ਹੈ।",
            englishTranslation: "This is the English translation."
        )

        try cache.write(payload)

        let decoded = try cache.read()
        XCTAssertEqual(decoded.dateKey, payload.dateKey)
        XCTAssertEqual(decoded.content, payload.content)
        XCTAssertEqual(decoded.sourceURL, payload.sourceURL)
        XCTAssertEqual(decoded.punjabiExplanation, payload.punjabiExplanation)
        XCTAssertEqual(decoded.englishTranslation, payload.englishTranslation)
        XCTAssertEqual(decoded.generatedAt.timeIntervalSince1970, payload.generatedAt.timeIntervalSince1970, accuracy: 0.001)
    }

    func testUnavailablePayloadIsRejected() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let cache = HukamnamaWidgetCache(fileURL: url)
        let payload = HukamnamaWidgetPayload(
            generatedAt: .now,
            dateKey: "2026-08-31",
            content: .unavailable,
            sourceURL: try XCTUnwrap(URL(string: "https://sgpc.net/"))
        )
        XCTAssertThrowsError(try cache.write(payload))
    }
}
