import Foundation

final class SharedStorage {
    static let shared = SharedStorage()

    private enum Key {
        static let rotationFrequency = "rotationFrequency"
        static let displayLanguage = "displayLanguage"
        static let contentMode = "contentMode"
        static let favoriteSourceIDs = "favoriteSourceIDs"
        static let isPremium = "isPremiumEntitlement"
        static let colorTheme = "widgetColorTheme"
        static let fontOption = "gurbaniFontOption"
        static let frameStyle = "widgetFrameStyle"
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

    var colorTheme: WidgetColorTheme {
        get { value(for: Key.colorTheme, default: .classic) }
        set { set(newValue, for: Key.colorTheme) }
    }

    var fontOption: GurbaniFontOption {
        get { value(for: Key.fontOption, default: .system) }
        set { set(newValue, for: Key.fontOption) }
    }

    var frameStyle: WidgetFrameStyle {
        get { value(for: Key.frameStyle, default: .plain) }
        set { set(newValue, for: Key.frameStyle) }
    }

    /// The theme/font/frame that should actually render, falling back to the
    /// free defaults if the cached entitlement has lapsed since the user last
    /// picked one.
    var effectiveColorTheme: WidgetColorTheme { isPremium ? colorTheme : .classic }
    var effectiveFontOption: GurbaniFontOption { isPremium ? fontOption : .system }
    var effectiveFrameStyle: WidgetFrameStyle { isPremium ? frameStyle : .plain }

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
