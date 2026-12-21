import Foundation

/// When a Hukamnama widget should next look for a new Hukamnama. The server publishes
/// between about 4:30 and 9:15 in Amritsar, so it looks often then and rarely otherwise,
/// which keeps well inside the refreshes iOS allows a widget each day.
enum HukamnamaRefreshSchedule {
    private static let opening: TimeInterval = 4.75 * 3_600
    private static let closing: TimeInterval = 10 * 3_600

    static func nextCheck(after date: Date, hasToday: Bool) -> Date {
        let nextMidnight = HukamnamaDay.nextBoundary(after: date)
        let midnight = nextMidnight.addingTimeInterval(-86_400)
        let sinceMidnight = date.timeIntervalSince(midnight)
        if hasToday { return nextMidnight.addingTimeInterval(opening) }
        if sinceMidnight < opening { return midnight.addingTimeInterval(opening) }
        if sinceMidnight < closing { return date.addingTimeInterval(30 * 60) }
        return min(date.addingTimeInterval(2 * 3_600), nextMidnight.addingTimeInterval(opening))
    }
}
