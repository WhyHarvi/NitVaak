import XCTest
@testable import NitVaak

final class HukamnamaWidgetCacheTests: XCTestCase {
    func testVerifiedPayloadRoundTrips() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        let cache = HukamnamaWidgetCache(fileURL: url)
        let payload = HukamnamaWidgetPayload(
            generatedAt: .now,
            dateKey: "2026-08-31",
            content: WidgetGurbaniPayload(id: "7J3", gurmukhi: "ਸਤਿਗੁਰ", ang: 690, sourceLabel: "SGPC"),
            sourceURL: try XCTUnwrap(URL(string: "https://sgpc.net/31-aug-2026/"))
        )

        try cache.write(payload)

        XCTAssertEqual(try cache.read(), payload)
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
