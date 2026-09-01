import XCTest
@testable import NitVaak

final class ShortGurbaniRepositoryTests: XCTestCase {
    func testBundledDatasetIsValidAndSourceBacked() {
        let entries = ShortGurbaniRepository().all()
        XCTAssertGreaterThanOrEqual(entries.count, 2_500)
        XCTAssertTrue(entries.allSatisfy(\.isValid))
        XCTAssertTrue(entries.allSatisfy { (1...2).contains($0.lineCount) })
        XCTAssertTrue(entries.allSatisfy { !$0.sourceLineIDs.isEmpty && !$0.sourceReference.isEmpty })
        XCTAssertEqual(Set(entries.map(\.gurmukhiText)).count, entries.count)
        XCTAssertTrue(entries.allSatisfy { $0.gurmukhiText.hasSuffix("॥") })
        XCTAssertTrue(entries.allSatisfy { !($0.translation?.isEmpty ?? true) })
        XCTAssertTrue(entries.allSatisfy { !($0.punjabiTranslation?.isEmpty ?? true) })
    }

    func testDailySelectionIsStableWithinADay() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "America/Toronto"))
        let repository = ShortGurbaniRepository(data: try bundledData(), calendar: calendar)
        let morning = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 9, day: 1, hour: 8)))
        let evening = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 9, day: 1, hour: 22)))
        XCTAssertEqual(repository.gurbaniForDate(morning)?.id, repository.gurbaniForDate(evening)?.id)
    }

    func testSuitabilityRejectsLongFormContentFromSmallWidgets() throws {
        let entry = try XCTUnwrap(ShortGurbaniRepository().all().first)
        let denied = GurbaniContent(
            id: "long",
            type: .hukamnama,
            shortGurbani: nil,
            widgetSuitability: entry.widgetSuitability,
            isApprovedWidgetExcerpt: true
        )
        XCTAssertFalse(isSuitable(denied, for: .small))
    }

    private func bundledData() throws -> Data {
        let url = try XCTUnwrap(Bundle.main.url(forResource: SharedConstants.shortGurbaniResourceName, withExtension: "json"))
        return try Data(contentsOf: url)
    }
}
