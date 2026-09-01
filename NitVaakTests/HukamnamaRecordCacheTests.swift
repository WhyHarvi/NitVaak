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
            fetchedAt: .now,
            datasetVersion: SharedConstants.datasetVersion
        )

        try cache.save(record)

        XCTAssertEqual(try cache.record(for: date), record)
        XCTAssertNil(try cache.record(for: HukamnamaDay.nextBoundary(after: date)))
    }
}
