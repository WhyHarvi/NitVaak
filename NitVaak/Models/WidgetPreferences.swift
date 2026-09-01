import Foundation

enum RotationFrequency: String, Codable, CaseIterable, Identifiable {
    case hourly
    case everyThreeHours
    case daily

    var id: String { rawValue }

    var title: String {
        switch self {
        case .hourly: "Hourly"
        case .everyThreeHours: "Every 3 hours"
        case .daily: "Daily"
        }
    }
}

enum DisplayLanguage: String, Codable, CaseIterable, Identifiable {
    case gurmukhiOnly
    case gurmukhiPunjabi
    case gurmukhiEnglish

    var id: String { rawValue }

    var title: String {
        switch self {
        case .gurmukhiOnly: "Gurmukhi only"
        case .gurmukhiPunjabi: "Gurmukhi + Punjabi"
        case .gurmukhiEnglish: "Gurmukhi + English"
        }
    }
}

enum ContentMode: String, Codable, CaseIterable, Identifiable {
    case verses
    case favorites

    var id: String { rawValue }
    var title: String { self == .verses ? "Gurbani verses" : "Favorites" }
}

struct WidgetPreferences: Equatable {
    var rotationFrequency: RotationFrequency
    var displayLanguage: DisplayLanguage
    var contentMode: ContentMode
    var colorTheme: WidgetColorTheme
    var fontOption: GurbaniFontOption
    var frameStyle: WidgetFrameStyle
}

