import SwiftUI
import UIKit

extension Color {
    init(light: Color, dark: Color) {
        self = Color(UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
    }
}

/// Widget background/accent theme. `.classic` is free and follows the system
/// light/dark appearance; every other case is a premium unlock gated behind
/// `StoreService.isPremium` and is a deliberately fixed look regardless of system
/// appearance — that fixed styling is the point of choosing one. Applies to widgets
/// only — the main app keeps its own fixed `NitVaakTheme`.
enum WidgetColorTheme: String, Codable, CaseIterable, Identifiable {
    case classic
    case midnight
    case ivoryGold
    case duskRose

    var id: String { rawValue }

    var title: String {
        switch self {
        case .classic: "Classic"
        case .midnight: "Midnight"
        case .ivoryGold: "Ivory & Gold"
        case .duskRose: "Dusk Rose"
        }
    }

    var isPremium: Bool { self != .classic }

    var palette: WidgetThemePalette {
        switch self {
        case .classic:
            WidgetThemePalette(
                background: Color(
                    light: Color(red: 0.91, green: 0.86, blue: 0.78),
                    dark: Color(red: 0.12, green: 0.13, blue: 0.12)
                ),
                accent: Color(
                    light: Color(red: 0.69, green: 0.55, blue: 0.43),
                    dark: Color(red: 0.64, green: 0.53, blue: 0.41)
                ),
                symbol: Color(
                    light: Color(red: 0.31, green: 0.38, blue: 0.24),
                    dark: Color(red: 0.64, green: 0.72, blue: 0.56)
                ),
                primaryText: Color(
                    light: Color(red: 0.16, green: 0.16, blue: 0.14),
                    dark: Color(red: 0.93, green: 0.93, blue: 0.90)
                ),
                secondaryText: Color(
                    light: Color(red: 0.16, green: 0.16, blue: 0.14).opacity(0.6),
                    dark: Color(red: 0.93, green: 0.93, blue: 0.90).opacity(0.6)
                )
            )
        case .midnight:
            WidgetThemePalette(
                background: Color(red: 0.10, green: 0.12, blue: 0.20),
                accent: Color(red: 0.80, green: 0.67, blue: 0.41),
                symbol: Color(red: 0.80, green: 0.67, blue: 0.41),
                primaryText: Color(red: 0.95, green: 0.94, blue: 0.90),
                secondaryText: Color(red: 0.95, green: 0.94, blue: 0.90).opacity(0.62)
            )
        case .ivoryGold:
            WidgetThemePalette(
                background: Color(red: 0.97, green: 0.94, blue: 0.87),
                accent: Color(red: 0.55, green: 0.16, blue: 0.16),
                symbol: Color(red: 0.55, green: 0.16, blue: 0.16),
                primaryText: Color(red: 0.20, green: 0.14, blue: 0.10),
                secondaryText: Color(red: 0.20, green: 0.14, blue: 0.10).opacity(0.6)
            )
        case .duskRose:
            WidgetThemePalette(
                background: Color(red: 0.94, green: 0.87, blue: 0.87),
                accent: Color(red: 0.38, green: 0.20, blue: 0.30),
                symbol: Color(red: 0.38, green: 0.20, blue: 0.30),
                primaryText: Color(red: 0.24, green: 0.16, blue: 0.20),
                secondaryText: Color(red: 0.24, green: 0.16, blue: 0.20).opacity(0.6)
            )
        }
    }
}

struct WidgetThemePalette {
    let background: Color
    let accent: Color
    let symbol: Color
    let primaryText: Color
    let secondaryText: Color
}

/// Gurbani display typeface. `.system` is free; the rest are premium and require
/// their `.ttf` bundled as an `UIAppFonts` entry (see project.yml) since iOS's
/// system font falls back to a generic Gurmukhi face that doesn't vary by design.
enum GurbaniFontOption: String, Codable, CaseIterable, Identifiable {
    case system
    case balooPaaji2
    case muktaMahee

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: "System Serif"
        case .balooPaaji2: "Baloo Paaji"
        case .muktaMahee: "Mukta Mahee"
        }
    }

    var isPremium: Bool { self != .system }

    private var postScriptName: String? {
        switch self {
        case .system: nil
        case .balooPaaji2: "BalooPaaji2-Regular"
        case .muktaMahee: "MuktaMahee-Medium"
        }
    }

    func font(_ style: Font.TextStyle, weight: Font.Weight = .medium) -> Font {
        guard let postScriptName else {
            return .system(style, design: .serif).weight(weight)
        }
        return .custom(postScriptName, size: Self.approximateSize(for: style), relativeTo: style)
    }

    private static func approximateSize(for style: Font.TextStyle) -> CGFloat {
        switch style {
        case .largeTitle: 34
        case .title: 28
        case .title2: 22
        case .title3: 20
        case .headline, .body: 17
        case .callout: 16
        case .subheadline: 15
        case .footnote: 13
        case .caption: 12
        case .caption2: 11
        @unknown default: 17
        }
    }
}

/// Widget layout/decoration style — a border and ornamental treatment drawn
/// around a widget's content, independent of `WidgetColorTheme` (palette) and
/// `GurbaniFontOption` (typeface). `.plain` is free and matches NitVaak's
/// original borderless widgets; the others are premium. Only the widget
/// extension draws the actual decoration (see `WidgetFrame` in the
/// NitVaakWidget target) — this type just carries the choice.
enum WidgetFrameStyle: String, Codable, CaseIterable, Identifiable {
    case plain
    case framed
    case illuminated

    var id: String { rawValue }

    var title: String {
        switch self {
        case .plain: "Plain"
        case .framed: "Framed"
        case .illuminated: "Illuminated"
        }
    }

    var isPremium: Bool { self != .plain }
}
