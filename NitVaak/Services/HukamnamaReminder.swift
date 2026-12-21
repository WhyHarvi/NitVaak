import Foundation
import UserNotifications

/// What `HukamnamaReminder` needs from iOS, so tests can stand in for it.
protocol ReminderCenter: Sendable {
    /// Nil until the person has been asked.
    func isAllowed() async -> Bool?
    func requestPermission() async -> Bool
    func schedule(hour: Int, minute: Int) async
    func cancel() async
}

struct SystemReminderCenter: ReminderCenter {
    static let identifier = "daily-hukamnama"

    func isAllowed() async -> Bool? {
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .notDetermined: nil
        case .denied: false
        default: true
        }
    }

    func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func schedule(hour: Int, minute: Int) async {
        // Set on the phone in advance, so it can't quote the day's Gurbani or promise
        // that a new Hukamnama is already out.
        let content = UNMutableNotificationContent()
        content.title = "ੴ ਹੁਕਮਨਾਮਾ ਸਾਹਿਬ"
        content.body = "Take a quiet moment with the Hukamnama from Sri Harmandir Sahib."
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: DateComponents(hour: hour, minute: minute),
            repeats: true
        )
        // The same identifier replaces the earlier reminder instead of adding another.
        try? await UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: Self.identifier, content: content, trigger: trigger)
        )
    }

    func cancel() async {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.identifier])
    }
}

/// The daily Hukamnama reminder: a notification from the phone itself, with no server
/// and no account. Off until switched on, which is also when iOS asks for permission.
@MainActor
final class HukamnamaReminder: ObservableObject {
    private enum Key {
        static let isOn = "hukamnamaReminderOn"
        static let minutes = "hukamnamaReminderMinutes"
    }

    @Published private(set) var isOn: Bool
    /// iOS is blocking NitVaak's notifications; only the Settings app can change that.
    @Published private(set) var isBlocked = false
    /// Minutes after midnight, in the phone's own time zone.
    @Published private(set) var minutes: Int

    private let center: ReminderCenter
    private let defaults: UserDefaults

    init(center: ReminderCenter = SystemReminderCenter(), defaults: UserDefaults = .standard) {
        self.center = center
        self.defaults = defaults
        isOn = defaults.bool(forKey: Key.isOn)
        minutes = defaults.object(forKey: Key.minutes) as? Int ?? 7 * 60
    }

    func setOn(_ on: Bool) async {
        guard on else {
            save(isOn: false)
            await center.cancel()
            return
        }
        // Shows as on straight away; goes back off if permission is refused.
        isOn = true
        let isAllowed = if let known = await center.isAllowed() { known } else { await center.requestPermission() }
        isBlocked = !isAllowed
        save(isOn: isAllowed)
        if isAllowed { await schedule() }
    }

    func setMinutes(_ newValue: Int) async {
        minutes = newValue
        defaults.set(newValue, forKey: Key.minutes)
        if isOn { await schedule() }
    }

    /// Notices permission changed in the Settings app while NitVaak was away.
    func refresh() async {
        isBlocked = await center.isAllowed() == false
    }

    private func schedule() async {
        await center.schedule(hour: minutes / 60, minute: minutes % 60)
    }

    private func save(isOn: Bool) {
        self.isOn = isOn
        defaults.set(isOn, forKey: Key.isOn)
    }

    /// When the day's Hukamnama is usually out, on this phone's clock.
    static func usualPublishingTime(in timeZone: TimeZone = .current, on date: Date = .now) -> String {
        let published = HukamnamaDay.nextBoundary(after: date).addingTimeInterval(9.25 * 3_600)
        var style = Date.FormatStyle.dateTime.hour().minute()
        style.timeZone = timeZone
        return published.formatted(style)
    }
}
