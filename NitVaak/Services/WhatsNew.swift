import Foundation

/// Decides whether to show the What's New screen: once, after an update, to people
/// who already used an earlier version. New users never see it.
enum WhatsNew {
    /// Change this when there is something new to announce.
    static let version = "1.1"

    /// Files every earlier version wrote on its first launch. Must be read before this
    /// launch writes them, so `NitVaakApp` asks as it starts.
    static func hasUsedAppBefore(fileManager: FileManager = .default) -> Bool {
        let cache = fileManager
            .containerURL(forSecurityApplicationGroupIdentifier: SharedConstants.appGroupIdentifier)?
            .appendingPathComponent(SharedConstants.widgetCacheFilename)
        return cache.map { fileManager.fileExists(atPath: $0.path) } ?? false
            || !HukamnamaRecordCache().cachedDateKeys().isEmpty
    }

    static func shouldShow(lastSeen: String, hasUsedAppBefore: Bool) -> Bool {
        hasUsedAppBefore && lastSeen != version
    }
}
