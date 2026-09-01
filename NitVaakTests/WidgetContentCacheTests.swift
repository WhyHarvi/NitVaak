import XCTest
@testable import NitVaak

final class WidgetContentCacheTests: XCTestCase {
    func testPayloadRoundTripsAndOrdersEntries() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        let cache = WidgetContentCache(fileURL: url)
        let later = WidgetTimelineEntryPayload(date: Date(timeIntervalSince1970: 200), frequency: .hourly, content: content("later"))
        let earlier = WidgetTimelineEntryPayload(date: Date(timeIntervalSince1970: 100), frequency: .hourly, content: content("earlier"))
        try cache.write(WidgetTimelinePayload(generatedAt: .now, entries: [later, earlier]))
        let decoded = try cache.read()
        XCTAssertEqual(decoded.entries.map(\.content.id), ["earlier", "later"])
    }

    func testTimelineIncludesCurrentAndFutureEntries() {
        let entries = [
            WidgetTimelineEntryPayload(date: Date(timeIntervalSince1970: 100), frequency: .hourly, content: content("current")),
            WidgetTimelineEntryPayload(date: Date(timeIntervalSince1970: 200), frequency: .hourly, content: content("future")),
            WidgetTimelineEntryPayload(date: Date(timeIntervalSince1970: 50), frequency: .daily, content: content("daily"))
        ]
        let payload = WidgetTimelinePayload(generatedAt: .now, entries: entries)
        XCTAssertEqual(payload.entries(for: .hourly, at: Date(timeIntervalSince1970: 150)).map(\.content.id), ["current", "future"])
    }

    func testEmptyCacheFailsInsteadOfInventingContent() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let cache = WidgetContentCache(fileURL: url)
        XCTAssertThrowsError(try cache.read())
        XCTAssertEqual(WidgetGurbaniPayload.unavailable.id, "unavailable")
    }

    private func content(_ id: String) -> WidgetGurbaniPayload {
        WidgetGurbaniPayload(id: id, gurmukhi: "Development-only test value", ang: nil, sourceLabel: "Test")
    }
}

