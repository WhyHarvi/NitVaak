import Foundation

extension Data.WritingOptions {
    /// Widgets redraw while the phone is locked, so their files must stay readable then.
    /// They hold only published Gurbani.
    static let widgetReadable: Data.WritingOptions = .completeFileProtectionUntilFirstUserAuthentication
}

final class SharedStorage {
    static let shared = SharedStorage()

    private enum Key {
        static let rotationFrequency = "rotationFrequency"
        static let displayLanguage = "displayLanguage"
        static let contentMode = "contentMode"
        static let favoriteSourceIDs = "favoriteSourceIDs"
        static let isPremium = "isPremiumEntitlement"
        static let widgetDesign = "widgetDesign"
        // Written by builds before Widget Studio; read only to migrate.
        static let legacyColorTheme = "widgetColorTheme"
        static let legacyFontOption = "gurbaniFontOption"
        static let legacyFrameStyle = "widgetFrameStyle"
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
        get { value(for: Key.displayLanguage, default: .gurmukhiPunjabi) }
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

    /// Cached mirror of `StoreService.isPremium`, written by the main app so the
    /// widget extension can gate premium rendering without calling StoreKit itself.
    var isPremium: Bool {
        get { defaults?.bool(forKey: Key.isPremium) ?? false }
        set { defaults?.set(newValue, forKey: Key.isPremium) }
    }

    /// The app-wide widget design edited in Widget Studio. Until one is saved,
    /// it is built from the separate theme/font/frame keys earlier builds wrote.
    var widgetDesign: WidgetDesign {
        get {
            if let data = defaults?.data(forKey: Key.widgetDesign),
               let design = try? JSONDecoder().decode(WidgetDesign.self, from: data) {
                return design
            }
            return WidgetDesign(
                colorTheme: value(for: Key.legacyColorTheme, default: .classic),
                fontOption: value(for: Key.legacyFontOption, default: .system),
                frameStyle: value(for: Key.legacyFrameStyle, default: .plain)
            )
        }
        set { defaults?.set(try? JSONEncoder().encode(newValue), forKey: Key.widgetDesign) }
    }

    /// The design that should actually render, with premium parts falling back
    /// to the free defaults if the cached entitlement has lapsed since the user
    /// last picked them.
    var effectiveWidgetDesign: WidgetDesign { widgetDesign.available(isPremium: isPremium) }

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
