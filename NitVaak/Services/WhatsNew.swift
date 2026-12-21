import Foundation

/// Decides what the What's New screen shows: once after an update, everything that is
/// new since the version a person last saw. New users never see it.
enum WhatsNew {
    enum Item: CaseIterable {
        case reminder, share, lockScreen
        case freeDesigns, compactWidget, selfUpdating

        var version: String {
            switch self {
            case .reminder, .share, .lockScreen: "1.2"
            case .freeDesigns, .compactWidget, .selfUpdating: "1.1"
            }
        }
    }

    /// What the sheet opens with, so it can never open before its list is ready.
    struct Announcement: Identifiable {
        let id = UUID()
        let items: [Item]
    }

    /// The newest version with something to announce.
    static let version = "1.2"

    /// Files every earlier version wrote on its first launch. Must be read before this
    /// launch writes them, so `NitVaakApp` asks as it starts.
    static func hasUsedAppBefore(fileManager: FileManager = .default) -> Bool {
        let cache = fileManager
            .containerURL(forSecurityApplicationGroupIdentifier: SharedConstants.appGroupIdentifier)?
            .appendingPathComponent(SharedConstants.widgetCacheFilename)
        return cache.map { fileManager.fileExists(atPath: $0.path) } ?? false
            || !HukamnamaRecordCache().cachedDateKeys().isEmpty
    }

    /// `lastSeen` is empty for people coming from 1.0, which had no What's New screen.
    static func items(lastSeen: String, hasUsedAppBefore: Bool) -> [Item] {
        guard hasUsedAppBefore else { return [] }
        return Item.allCases.filter { $0.version.compare(lastSeen, options: .numeric) == .orderedDescending }
    }
}
