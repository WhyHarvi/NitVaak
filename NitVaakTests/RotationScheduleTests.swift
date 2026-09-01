import XCTest
@testable import NitVaak

final class RotationScheduleTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        return calendar
    }

    func testSameHourHasSamePeriod() throws {
        let first = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 8, day: 31, hour: 17, minute: 1)))
        let second = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 8, day: 31, hour: 17, minute: 59)))
        XCTAssertEqual(RotationSchedule.periodIndex(for: first, frequency: .hourly, calendar: calendar), RotationSchedule.periodIndex(for: second, frequency: .hourly, calendar: calendar))
    }

    func testDifferentHoursHaveDeterministicDifferentPeriods() throws {
        let first = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 8, day: 31, hour: 17)))
        let second = try XCTUnwrap(calendar.date(byAdding: .hour, value: 1, to: first))
        XCTAssertEqual(RotationSchedule.periodIndex(for: second, frequency: .hourly, calendar: calendar) - RotationSchedule.periodIndex(for: first, frequency: .hourly, calendar: calendar), 1)
    }

    func testDailyPeriodIsStableAcrossDay() throws {
        let morning = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 8, day: 31, hour: 1)))
        let evening = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 8, day: 31, hour: 23)))
        XCTAssertEqual(RotationSchedule.periodIndex(for: morning, frequency: .daily, calendar: calendar), RotationSchedule.periodIndex(for: evening, frequency: .daily, calendar: calendar))
    }

    func testThreeHourBlocks() throws {
        let first = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 8, day: 31, hour: 3)))
        let sameBlock = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 8, day: 31, hour: 5, minute: 59)))
        let nextBlock = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 8, day: 31, hour: 6)))
        let index = RotationSchedule.periodIndex(for: first, frequency: .everyThreeHours, calendar: calendar)
        XCTAssertEqual(index, RotationSchedule.periodIndex(for: sameBlock, frequency: .everyThreeHours, calendar: calendar))
        XCTAssertEqual(index + 1, RotationSchedule.periodIndex(for: nextBlock, frequency: .everyThreeHours, calendar: calendar))
    }
}
