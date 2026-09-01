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

    func testMismatchedAngNeverDisplaysShabad() throws {
        let repository = try makeRepository()
        let record = HukamnamaRecord(
            id: "wrong-ang",
            date: Date(timeIntervalSince1970: 1_700_000_000),
            ang: 99,
            startingLineID: "a001",
            shabadID: "abc",
            endingLineID: "a002",
            source: .sgpc
        )
        let service = HukamnamaService(
            hukamnamaRepository: BundledHukamnamaRepository(records: [record]),
            gurbaniRepository: repository
        )
        XCTAssertThrowsError(try service.resolve(record)) { error in
            XCTAssertEqual(error as? HukamnamaServiceError, .angMismatch(expected: 99, actual: 1))
        }
    }

    func testReversedBoundariesNeverDisplayShabad() throws {
        let repository = try makeRepository()
        let record = HukamnamaRecord(
            id: "reversed-lines",
            date: Date(timeIntervalSince1970: 1_700_000_000),
            ang: 1,
            startingLineID: "a002",
            shabadID: "abc",
            endingLineID: "a001",
            source: .sgpc
        )
        let service = HukamnamaService(
            hukamnamaRepository: BundledHukamnamaRepository(records: [record]),
            gurbaniRepository: repository
        )
        XCTAssertThrowsError(try service.resolve(record)) { error in
            XCTAssertEqual(error as? HukamnamaServiceError, .boundaryOrderMismatch)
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
