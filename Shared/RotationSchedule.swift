import Foundation

enum RotationSchedule {
    static func periodIndex(for date: Date, frequency: RotationFrequency, calendar: Calendar = .current) -> Int {
        let components = calendar.dateComponents([.year, .month, .day, .hour], from: date)
        let year = components.year ?? 0
        let month = components.month ?? 0
        let day = components.day ?? 0
        let hour = components.hour ?? 0
        let dayKey = year * 10_000 + month * 100 + day

        switch frequency {
        case .hourly:
            return dayKey * 24 + hour
        case .everyThreeHours:
            return dayKey * 8 + hour / 3
        case .daily:
            return dayKey
        }
    }

    static func startOfPeriod(for date: Date, frequency: RotationFrequency, calendar: Calendar = .current) -> Date {
        switch frequency {
        case .daily:
            return calendar.startOfDay(for: date)
        case .hourly, .everyThreeHours:
            let startOfDay = calendar.startOfDay(for: date)
            let hour = calendar.component(.hour, from: date)
            let periodHour = frequency == .hourly ? hour : (hour / 3) * 3
            return calendar.date(byAdding: .hour, value: periodHour, to: startOfDay) ?? date
        }
    }

    static func nextBoundary(after date: Date, frequency: RotationFrequency, calendar: Calendar = .current) -> Date {
        let start = startOfPeriod(for: date, frequency: frequency, calendar: calendar)
        switch frequency {
        case .hourly:
            return calendar.date(byAdding: .hour, value: 1, to: start) ?? date.addingTimeInterval(3_600)
        case .everyThreeHours:
            return calendar.date(byAdding: .hour, value: 3, to: start) ?? date.addingTimeInterval(10_800)
        case .daily:
            return calendar.date(byAdding: .day, value: 1, to: start) ?? date.addingTimeInterval(86_400)
        }
    }
}

