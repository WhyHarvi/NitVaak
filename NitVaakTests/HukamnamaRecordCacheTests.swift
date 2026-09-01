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
        XCTAssertNil(cache.record(for: HukamnamaDay.nextBoundary(after: date)))
    }

    func testDistinctDatesPersistIndependently() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        let cache = HukamnamaRecordCache(fileURL: url)
        let firstDate = try XCTUnwrap(HukamnamaDay.date(from: "2026-08-30"))
        let secondDate = try XCTUnwrap(HukamnamaDay.date(from: "2026-08-31"))
        let first = record(id: "2026-08-30", date: firstDate, shabadID: "aaa")
        let second = record(id: "2026-08-31", date: secondDate, shabadID: "bbb")

        try cache.save(first)
        try cache.save(second)

        XCTAssertEqual(cache.record(for: firstDate)?.shabadID, "aaa")
        XCTAssertEqual(cache.record(for: secondDate)?.shabadID, "bbb")
        XCTAssertEqual(cache.cachedDateKeys(), ["2026-08-30", "2026-08-31"])
    }

    func testCorruptCacheFileIsTreatedAsEmpty() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        try Data("not valid json".utf8).write(to: url)
        let cache = HukamnamaRecordCache(fileURL: url)
        let date = try XCTUnwrap(HukamnamaDay.date(from: "2026-08-31"))

        XCTAssertNil(cache.record(for: date))
        XCTAssertTrue(cache.cachedDateKeys().isEmpty)
    }

    private func record(id: String, date: Date, shabadID: String) -> HukamnamaRecord {
        HukamnamaRecord(
            id: id,
            date: date,
            ang: 690,
            startingLineID: "7Q7V",
            shabadID: shabadID,
            endingLineID: "N17H",
            source: .sgpc,
            sourceURL: URL(string: "https://sgpc.net/\(id)/"),
            fetchedAt: date,
            datasetVersion: SharedConstants.datasetVersion,
            punjabiExplanation: "ਇਹ ਪੰਜਾਬੀ ਵਿਆਖਿਆ ਹੈ।",
            englishTranslation: "This is the English translation."
        )
    }
}
