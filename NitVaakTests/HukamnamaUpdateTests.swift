import XCTest
@testable import NitVaak

/// Resolving and choosing lines for real Hukamnamas from the bundled database.
final class HukamnamaPassageTests: XCTestCase {
    /// 19 December 2026, Ang 709: a salok and its pauri, two entries in the corpus.
    func testSalokAndPauriAreJoinedInScriptureOrder() throws {
        let resolved = try resolve(shabadID: "AGU", start: "6ND3", end: "RKTF", ang: 709)
        XCTAssertEqual(resolved.shabad.lines.first?.id, "6ND3")
        XCTAssertEqual(resolved.shabad.lines.last?.id, "RKTF")
        XCTAssertEqual(Set(resolved.shabad.lines.map(\.shabadID)), ["AGU", "G4P"])
        XCTAssertEqual(resolved.shabad.lines.map(\.order), resolved.shabad.lines.map(\.order).sorted())
    }

    /// 24 October 2026, Ang 718: the Hukamnama ends before the corpus entry does.
    func testOnlyTheHukamnamasOwnLinesAreShown() throws {
        let whole = try XCTUnwrap(try repository().shabad(id: "BLU"))
        let end = whole.lines[whole.lines.count / 2].id
        let resolved = try resolve(shabadID: "BLU", start: whole.lines[0].id, end: end, ang: nil)
        XCTAssertEqual(resolved.shabad.lines.last?.id, end)
        XCTAssertLessThan(resolved.shabad.lines.count, whole.lines.count)
    }

    func testAnImplausiblyLongPassageIsRejected() throws {
        XCTAssertThrowsError(try resolve(shabadID: "M34", start: "50SK", end: "RKTF", ang: nil)) { error in
            XCTAssertEqual(error as? HukamnamaServiceError, .endingLineMismatch("RKTF"))
        }
    }

    func testJoinedPassageOnAnotherAngIsRejected() {
        XCTAssertThrowsError(try resolve(shabadID: "AGU", start: "6ND3", end: "RKTF", ang: 12))
    }

    /// 20 December 2026: the medium widget showed only ੴ ਸਤਿਗੁਰ ਪ੍ਰਸਾਦਿ.
    func testWidgetExcerptIsNeverTheInvocation() throws {
        let shabad = try XCTUnwrap(try repository().shabad(id: "M34"))
        XCTAssertEqual(RotationService.widgetLine(from: shabad)?.id, "MYEQ")
        XCTAssertFalse(RotationService.widgetLines(from: shabad, limit: 3).contains { $0.gurmukhi.hasPrefix("ੴ") })
    }

    /// 19 December 2026: "ਪਉੜੀ ॥" in the middle is a heading, not an excerpt.
    func testWidgetExcerptIsNeverAHeadingInsideAVaar() throws {
        let resolved = try resolve(shabadID: "AGU", start: "6ND3", end: "RKTF", ang: 709)
        let picked = RotationService.widgetLines(from: resolved.shabad, limit: 3).map(\.id)
        XCTAssertEqual(picked.count, 3)
        XCTAssertFalse(picked.contains("6ND3"))
        XCTAssertFalse(picked.contains("X5NL"))
        let other = try resolve(shabadID: "ZKW", start: "X8ND", end: "08DT", ang: 594)
        let headings = Set(Dictionary(grouping: other.shabad.lines, by: \.shabadID).values.compactMap(\.first?.id))
        XCTAssertGreaterThan(headings.count, 1)
        XCTAssertTrue(headings.isDisjoint(with: RotationService.widgetLines(from: other.shabad, limit: 3).map(\.id)))
    }

    private func repository() throws -> GurbaniRepository { try Self.repository() }

    static func repository() throws -> GurbaniRepository {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "gurbani", withExtension: "sqlite"))
        return GurbaniRepository(database: try GurbaniDatabase(url: url))
    }

    private func resolve(shabadID: String, start: String, end: String, ang: Int?) throws -> ResolvedHukamnama {
        try HukamnamaService(
            hukamnamaRepository: BundledHukamnamaRepository(records: []),
            gurbaniRepository: try repository()
        ).resolve(HukamnamaRecord(
            id: "test", date: .now, ang: ang, startingLineID: start, shabadID: shabadID, endingLineID: end, source: .sgpc
        ))
    }
}

/// The widget fetching a new Hukamnama without the app being opened.
final class HukamnamaWidgetUpdaterTests: XCTestCase {
    private let now = HukamnamaDay.date(from: "2026-12-20")!.addingTimeInterval(8 * 3_600)

    func testAnOlderHukamnamaIsReplacedAndSaved() async throws {
        let cache = makeCache()
        let updated = await updater(.success("2026-12-20")).update(payload("2026-12-18"), cache: cache, now: now)
        XCTAssertEqual(updated?.dateKey, "2026-12-20")
        XCTAssertEqual(updated?.openingLines?.count, 5)
        XCTAssertEqual(try cache.read().dateKey, "2026-12-20")
    }

    func testTodaysHukamnamaIsNotFetchedAgain() async {
        let remote = StubRemote(result: .success("2026-12-20"))
        _ = await updater(remote).update(payload("2026-12-20"), cache: makeCache(), now: now)
        XCTAssertEqual(remote.calls, 0)
    }

    func testNothingNewerOrNoConnectionKeepsWhatIsThere() async {
        let cached = payload("2026-12-19")
        let same = await updater(.success("2026-12-19")).update(cached, cache: makeCache(), now: now)
        XCTAssertEqual(same, cached)
        let older = await updater(.success("2026-12-18")).update(cached, cache: makeCache(), now: now)
        XCTAssertEqual(older, cached)
        let offline = await updater(.failure(URLError(.notConnectedToInternet))).update(cached, cache: makeCache(), now: now)
        XCTAssertEqual(offline, cached)
        let empty = await updater(.failure(URLError(.notConnectedToInternet))).update(nil, cache: makeCache(), now: now)
        XCTAssertNil(empty)
    }

    func testChecksOftenInTheMorningAndRarelyOtherwise() {
        let midnight = HukamnamaDay.date(from: "2026-12-20")!
        func next(_ hour: Double, hasToday: Bool) -> Double {
            HukamnamaRefreshSchedule.nextCheck(after: midnight.addingTimeInterval(hour * 3_600), hasToday: hasToday)
                .timeIntervalSince(midnight) / 3_600
        }
        XCTAssertEqual(next(1, hasToday: false), 4.75)
        XCTAssertEqual(next(6, hasToday: false), 6.5)
        XCTAssertEqual(next(6, hasToday: true), 28.75)
        XCTAssertEqual(next(14, hasToday: false), 16)
        XCTAssertEqual(next(23.5, hasToday: false), 25.5)

        // A day on which nothing is ever published stays well inside iOS's daily budget.
        var hour = 0.0, checks = 0
        while hour < 24 { hour = next(hour, hasToday: false); checks += 1 }
        XCTAssertLessThan(checks, 25)
    }

    private func updater(_ result: Result<String, Error>) -> HukamnamaWidgetUpdater { updater(StubRemote(result: result)) }

    private func updater(_ remote: StubRemote) -> HukamnamaWidgetUpdater {
        HukamnamaWidgetUpdater(remoteRepository: remote, makeGurbaniRepository: { try HukamnamaPassageTests.repository() })
    }

    private func makeCache() -> HukamnamaWidgetCache {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return HukamnamaWidgetCache(fileURL: url)
    }

    private func payload(_ dateKey: String) -> HukamnamaWidgetPayload {
        HukamnamaWidgetPayload(
            generatedAt: now,
            dateKey: dateKey,
            content: WidgetGurbaniPayload(id: "old", gurmukhi: "ਇਕ ॥", ang: 1, sourceLabel: nil),
            sourceURL: URL(string: "https://sgpc.net/")!,
            openingLines: ["ਇਕ ॥"]
        )
    }
}

final class WhatsNewTests: XCTestCase {
    func testShownOnceToPeopleUpdatingAndNeverToNewUsers() {
        XCTAssertEqual(WhatsNew.items(lastSeen: "", hasUsedAppBefore: true), WhatsNew.Item.allCases)
        XCTAssertEqual(WhatsNew.items(lastSeen: "1.1", hasUsedAppBefore: true), [.reminder, .share, .lockScreen])
        XCTAssertEqual(WhatsNew.items(lastSeen: WhatsNew.version, hasUsedAppBefore: true), [])
        XCTAssertEqual(WhatsNew.items(lastSeen: "", hasUsedAppBefore: false), [])
    }

    func testCompactWidgetIsSuggestedOnlyToPeopleWithTheFullOne() {
        XCTAssertTrue(InstalledWidgets(total: 1, hukamnama: 1).couldTryCompactHukamnama)
        XCTAssertFalse(InstalledWidgets(total: 2, hukamnama: 1, compactHukamnama: 1).couldTryCompactHukamnama)
        XCTAssertFalse(InstalledWidgets(total: 1).couldTryCompactHukamnama)
    }
}

private final class StubRemote: RemoteHukamnamaRepositoryProtocol, @unchecked Sendable {
    private let result: Result<String, Error>
    private(set) var calls = 0

    init(result: Result<String, Error>) { self.result = result }

    func latest() async throws -> HukamnamaRecord {
        calls += 1
        return HukamnamaRecord(
            id: "stub", date: HukamnamaDay.date(from: try result.get())!, ang: 694,
            startingLineID: "50SK", shabadID: "M34", endingLineID: "NS8G",
            source: .sgpc, sourceURL: URL(string: "https://sgpc.net/")
        )
    }
    func today() async throws -> HukamnamaRecord { try await latest() }
    func hukamnama(for date: Date) async throws -> HukamnamaRecord { try await latest() }
    func availableDates(inMonth monthKey: String) async throws -> Set<String> { [] }
}
