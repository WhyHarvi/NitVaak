import XCTest
@testable import NitVaak

final class HukamnamaServiceTests: XCTestCase {
    func testValidRecordResolvesExactShabad() throws {
        let repository = try makeRepository()
        let record = record(shabadID: "abc", startingLineID: "a001")
        let service = HukamnamaService(
            hukamnamaRepository: BundledHukamnamaRepository(records: [record]),
            gurbaniRepository: repository
        )
        XCTAssertEqual(try service.resolve(record).shabad.id, "abc")
    }

    func testMissingShabadFailsExplicitly() throws {
        let repository = try makeRepository()
        let record = record(shabadID: "zzz", startingLineID: nil)
        let service = HukamnamaService(
            hukamnamaRepository: BundledHukamnamaRepository(records: [record]),
            gurbaniRepository: repository
        )
        XCTAssertThrowsError(try service.resolve(record)) { error in
            XCTAssertEqual(error as? HukamnamaServiceError, .unresolvedShabad("zzz"))
        }
    }

    func testMismatchedLineNeverDisplaysUnrelatedShabad() throws {
        let repository = try makeRepository()
        let record = record(shabadID: "abc", startingLineID: "d001")
        let service = HukamnamaService(
            hukamnamaRepository: BundledHukamnamaRepository(records: [record]),
            gurbaniRepository: repository
        )
        XCTAssertThrowsError(try service.resolve(record)) { error in
            XCTAssertEqual(error as? HukamnamaServiceError, .startingLineMismatch("d001"))
        }
    }

    private func record(shabadID: String, startingLineID: String?) -> HukamnamaRecord {
        HukamnamaRecord(
            id: "verified-test-reference",
            date: Date(timeIntervalSince1970: 1_700_000_000),
            ang: 1,
            startingLineID: startingLineID,
            shabadID: shabadID,
            endingLineID: nil,
            source: .bundled
        )
    }

    private func makeRepository() throws -> GurbaniRepository {
        let url = try TestFixtureDatabase.make(testCase: self)
        return GurbaniRepository(database: try GurbaniDatabase(url: url), sourceName: "NitVaak Test Fixture")
    }
}

