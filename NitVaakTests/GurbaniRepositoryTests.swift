import XCTest
@testable import NitVaak

final class GurbaniRepositoryTests: XCTestCase {
    func testDatabaseOpensAndKnownLineResolves() throws {
        let repository = try makeRepository()
        let line = try XCTUnwrap(repository.line(id: "a001"))
        XCTAssertEqual(line.sourceText, "Koj")
        XCTAssertEqual(line.gurmukhi, "ਖੋਜ")
        XCTAssertEqual(line.shabadID, "abc")
    }

    func testAngLookupAndLineOrdering() throws {
        let repository = try makeRepository()
        let lines = try repository.lines(onAng: 1)
        XCTAssertEqual(lines.map(\.id), ["a001", "a002"])
        XCTAssertEqual(lines.map(\.order), [1, 2])
    }

    func testShabadLinesAreOrdered() throws {
        let repository = try makeRepository()
        let shabad = try XCTUnwrap(repository.shabad(id: "abc"))
        XCTAssertEqual(shabad.lines.map(\.id), ["a001", "a002"])
        XCTAssertEqual(shabad.ang, 1)
    }

    private func makeRepository() throws -> GurbaniRepository {
        let url = try TestFixtureDatabase.make(testCase: self)
        return GurbaniRepository(database: try GurbaniDatabase(url: url), sourceName: "NitVaak Test Fixture")
    }
}

