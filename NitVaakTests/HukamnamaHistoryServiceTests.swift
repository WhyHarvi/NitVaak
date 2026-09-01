import XCTest
@testable import NitVaak

@MainActor
final class HukamnamaHistoryServiceTests: XCTestCase {
    func testSelectingAKnownDateResolvesTheShabad() async throws {
        let repository = try makeGurbaniRepository()
        let date = try XCTUnwrap(HukamnamaDay.date(from: "2026-08-31"))
        let record = record(date: date, shabadID: "abc", startingLineID: "a001")
        let service = HukamnamaHistoryService(
            remoteRepository: MockRemoteHukamnamaRepository(recordsByDate: ["2026-08-31": record]),
            gurbaniRepository: repository,
            recordCache: HukamnamaRecordCache(fileURL: temporaryCacheURL())
        )

        await service.select(date: date)

        XCTAssertEqual(service.state, .available)
        XCTAssertEqual(service.selected?.shabad.id, "abc")
    }

    func testSelectingADateWithNoRecordSurfacesUnavailable() async throws {
        let repository = try makeGurbaniRepository()
        let date = try XCTUnwrap(HukamnamaDay.date(from: "2026-08-15"))
        let service = HukamnamaHistoryService(
            remoteRepository: MockRemoteHukamnamaRepository(recordsByDate: [:]),
            gurbaniRepository: repository,
            recordCache: HukamnamaRecordCache(fileURL: temporaryCacheURL())
        )

        await service.select(date: date)

        guard case .unavailable = service.state else {
            return XCTFail("Expected an unavailable state")
        }
        XCTAssertNil(service.selected)
    }

    func testSelectingACachedDateDoesNotRequireTheNetwork() async throws {
        let repository = try makeGurbaniRepository()
        let date = try XCTUnwrap(HukamnamaDay.date(from: "2026-08-31"))
        let record = record(date: date, shabadID: "abc", startingLineID: "a001")
        let cache = HukamnamaRecordCache(fileURL: temporaryCacheURL())
        try cache.save(record)
        let service = HukamnamaHistoryService(
            remoteRepository: MockRemoteHukamnamaRepository(recordsByDate: [:]),
            gurbaniRepository: repository,
            recordCache: cache
        )

        await service.select(date: date)

        XCTAssertEqual(service.state, .available)
        XCTAssertEqual(service.selected?.shabad.id, "abc")
    }

    private func temporaryCacheURL() -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    private func record(date: Date, shabadID: String, startingLineID: String) -> HukamnamaRecord {
        HukamnamaRecord(
            id: "history-test-\(shabadID)",
            date: date,
            ang: 1,
            startingLineID: startingLineID,
            shabadID: shabadID,
            endingLineID: nil,
            source: .sgpc
        )
    }

    private func makeGurbaniRepository() throws -> GurbaniRepository {
        let url = try TestFixtureDatabase.make(testCase: self)
        return GurbaniRepository(database: try GurbaniDatabase(url: url), sourceName: "NitVaak Test Fixture")
    }
}

private final class MockRemoteHukamnamaRepository: RemoteHukamnamaRepositoryProtocol, @unchecked Sendable {
    private let recordsByDate: [String: HukamnamaRecord]

    init(recordsByDate: [String: HukamnamaRecord]) {
        self.recordsByDate = recordsByDate
    }

    func today() async throws -> HukamnamaRecord {
        guard let record = recordsByDate.values.first else { throw RemoteHukamnamaError.unavailable }
        return record
    }

    func latest() async throws -> HukamnamaRecord {
        guard let record = recordsByDate.values.max(by: { $0.date < $1.date }) else {
            throw RemoteHukamnamaError.unavailable
        }
        return record
    }

    func hukamnama(for date: Date) async throws -> HukamnamaRecord {
        guard let record = recordsByDate[HukamnamaDay.key(for: date)] else { throw RemoteHukamnamaError.unavailable }
        return record
    }

    func availableDates(inMonth monthKey: String) async throws -> Set<String> {
        Set(recordsByDate.keys.filter { $0.hasPrefix(monthKey) })
    }
}
