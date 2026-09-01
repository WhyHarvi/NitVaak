import Foundation

final class SharedStorage {
    static let shared = SharedStorage()

    private enum Key {
        static let rotationFrequency = "rotationFrequency"
        static let displayLanguage = "displayLanguage"
        static let contentMode = "contentMode"
        static let favoriteSourceIDs = "favoriteSourceIDs"
    }

    private let defaults: UserDefaults?

    init(suiteName: String = SharedConstants.appGroupIdentifier) {
        defaults = UserDefaults(suiteName: suiteName)
    }

    var rotationFrequency: RotationFrequency {
        get { value(for: Key.rotationFrequency, default: .daily) }
        set { set(newValue, for: Key.rotationFrequency) }
    }

    var displayLanguage: DisplayLanguage {
        get { value(for: Key.displayLanguage, default: .gurmukhiOnly) }
        set { set(newValue, for: Key.displayLanguage) }
    }

    var contentMode: ContentMode {
        get { value(for: Key.contentMode, default: .verses) }
        set { set(newValue, for: Key.contentMode) }
    }

    var favoriteSourceIDs: Set<String> {
        get { Set(defaults?.stringArray(forKey: Key.favoriteSourceIDs) ?? []) }
        set { defaults?.set(Array(newValue).sorted(), forKey: Key.favoriteSourceIDs) }
    }

    private func value<T: RawRepresentable>(for key: String, default fallback: T) -> T where T.RawValue == String {
        guard let rawValue = defaults?.string(forKey: key), let value = T(rawValue: rawValue) else {
            return fallback
        }
        return value
    }

    private func set<T: RawRepresentable>(_ value: T, for key: String) where T.RawValue == String {
        defaults?.set(value.rawValue, forKey: key)
    }
}
