import XCTest
@testable import NitVaak

final class HukamnamaRecordCacheTests: XCTestCase {
    func testOnlyReturnsRecordForSameAmritsarDay() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        let cache = HukamnamaRecordCache(fileURL: url)
        let date = try XCTUnwrap(HukamnamaDay.date(from: "2026-08-31"))
        let record = HukamnamaRecord(
            id: "2026-08-31",
            date: date,
            ang: 690,
            startingLineID: "7Q7V",
            shabadID: "7J3",
            endingLineID: "N17H",
            source: .sgpc,
            sourceURL: URL(string: "https://sgpc.net/31-aug-2026/"),
            fetchedAt: Date(timeIntervalSince1970: 1_788_225_300),
            datasetVersion: SharedConstants.datasetVersion,
            punjabiExplanation: "ਇਹ ਪੰਜਾਬੀ ਵਿਆਖਿਆ ਹੈ।",
            englishTranslation: "This is the English translation."
        )

        try cache.save(record)

        let cached = try XCTUnwrap(cache.record(for: date))
        XCTAssertEqual(cached.id, record.id)
        XCTAssertEqual(cached.shabadID, record.shabadID)
        XCTAssertEqual(cached.startingLineID, record.startingLineID)
        XCTAssertEqual(cached.endingLineID, record.endingLineID)
        XCTAssertEqual(cached.punjabiExplanation, record.punjabiExplanation)
        XCTAssertEqual(cached.englishTranslation, record.englishTranslation)
        XCTAssertEqual(cached.fetchedAt?.timeIntervalSince1970 ?? 0, record.fetchedAt?.timeIntervalSince1970 ?? 0, accuracy: 0.001)
        XCTAssertNil(try cache.record(for: HukamnamaDay.nextBoundary(after: date)))
    }
}
