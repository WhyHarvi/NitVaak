import XCTest
@testable import NitVaak

final class MonthCalendarViewTests: XCTestCase {
    /// Regression test: `Coordinator.components(for:)` used to run
    /// `Date` -> `DateComponents` through a calendar with no timezone set,
    /// which defaults to the device's local timezone. Since every `Date` it
    /// receives is anchored at Amritsar midnight (`HukamnamaDay`), any device
    /// west of India (including this Mac in EDT) would shift the result back
    /// a day — the calendar would highlight the day before the one actually
    /// tapped ("selecting the 2nd selects the 1st").
    func testSelectedDateComponentsMatchItsAmritsarDayRegardlessOfDeviceTimeZone() throws {
        let date = try XCTUnwrap(HukamnamaDay.date(from: "2026-08-31"))
        let coordinator = makeCoordinator(selectedDate: date)

        let components = coordinator.components(for: date)

        XCTAssertEqual(components.year, 2026)
        XCTAssertEqual(components.month, 8)
        XCTAssertEqual(components.day, 31)
    }

    func testDecoratedComponentsRoundTripToTheSameDayKeys() {
        let coordinator = makeCoordinator(availableDateKeys: ["2026-08-31", "2026-09-01"])

        let keys = Set(coordinator.decoratedComponents.compactMap { components -> String? in
            guard let year = components.year, let month = components.month, let day = components.day else { return nil }
            return String(format: "%04d-%02d-%02d", year, month, day)
        })

        XCTAssertEqual(keys, ["2026-08-31", "2026-09-01"])
    }

    private func makeCoordinator(
        availableDateKeys: Set<String> = [],
        selectedDate: Date = .now
    ) -> MonthCalendarView.Coordinator {
        let view = MonthCalendarView(
            availableDateKeys: availableDateKeys,
            maximumDate: .now,
            selectedDate: selectedDate,
            onVisibleMonthChange: { _ in },
            onSelect: { _ in }
        )
        return MonthCalendarView.Coordinator(parent: view)
    }
}
