import SwiftUI
import UIKit

extension Color {
    init(light: Color, dark: Color) {
        self = Color(UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
    }
}

/// Widget background/accent theme. `.classic` and `.paper` are free and follow
/// the system light/dark appearance; every other case is a deliberately fixed look
/// regardless of system appearance — that fixed styling is the point of choosing
/// one. All are free while `FeatureFlags.purchasesEnabled` is off. Applies to
/// widgets only — the main app keeps its own fixed `NitVaakTheme`.
enum WidgetColorTheme: String, Codable, CaseIterable, Identifiable {
    case classic
    case paper
    case darbar
    case amritVela
    case midnight
    case ivoryGold
    case kesri
    case neela
    case sarovar
    case duskRose

    var id: String { rawValue }

    var title: String {
        switch self {
        case .classic: "Classic"
        case .paper: "Paper"
        case .darbar: "Darbar"
        case .amritVela: "Amrit Vela"
        case .midnight: "Midnight"
        case .ivoryGold: "Ivory & Gold"
        case .kesri: "Kesri"
        case .neela: "Neela"
        case .sarovar: "Sarovar"
        case .duskRose: "Dusk Rose"
        }
    }

    var isPremium: Bool { FeatureFlags.purchasesEnabled && self != .classic && self != .paper }

    var palette: WidgetThemePalette {
        switch self {
        case .classic:
            WidgetThemePalette(
                backgroundStops: [
                    Color(light: Color(red: 0.925, green: 0.882, blue: 0.808), dark: Color(red: 0.135, green: 0.145, blue: 0.13)),
                    Color(light: Color(red: 0.890, green: 0.835, blue: 0.745), dark: Color(red: 0.095, green: 0.105, blue: 0.09))
                ],
                glow: Color(light: Color.white.opacity(0.38), dark: Color.white.opacity(0.04)),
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
        case .paper:
            WidgetThemePalette(
                backgroundStops: [
                    Color(light: Color(red: 0.995, green: 0.993, blue: 0.985), dark: Color(red: 0.115, green: 0.115, blue: 0.11)),
                    Color(light: Color(red: 0.955, green: 0.950, blue: 0.935), dark: Color(red: 0.06, green: 0.06, blue: 0.058))
                ],
                accent: Color(
                    light: Color(red: 0.55, green: 0.52, blue: 0.46),
                    dark: Color(red: 0.62, green: 0.60, blue: 0.55)
                ),
                symbol: Color(
                    light: Color(red: 0.13, green: 0.13, blue: 0.12),
                    dark: Color(red: 0.95, green: 0.94, blue: 0.91)
                ),
                primaryText: Color(
                    light: Color(red: 0.13, green: 0.13, blue: 0.12),
                    dark: Color(red: 0.95, green: 0.94, blue: 0.91)
                ),
                secondaryText: Color(
                    light: Color(red: 0.13, green: 0.13, blue: 0.12).opacity(0.55),
                    dark: Color(red: 0.95, green: 0.94, blue: 0.91).opacity(0.55)
                )
            )
        case .darbar:
            WidgetThemePalette(
                backgroundStops: [Color(red: 0.30, green: 0.06, blue: 0.09), Color(red: 0.13, green: 0.02, blue: 0.04)],
                glow: Color(red: 0.95, green: 0.75, blue: 0.40).opacity(0.22),
                accent: Color(red: 0.85, green: 0.69, blue: 0.42),
                symbol: Color(red: 0.92, green: 0.78, blue: 0.50),
                primaryText: Color(red: 0.97, green: 0.93, blue: 0.86),
                secondaryText: Color(red: 0.97, green: 0.93, blue: 0.86).opacity(0.68)
            )
        case .amritVela:
            WidgetThemePalette(
                backgroundStops: [
                    Color(red: 0.08, green: 0.10, blue: 0.24),
                    Color(red: 0.20, green: 0.16, blue: 0.36),
                    Color(red: 0.42, green: 0.27, blue: 0.43)
                ],
                glow: Color(red: 0.98, green: 0.70, blue: 0.52).opacity(0.38),
                glowCenter: .bottom,
                accent: Color(red: 0.97, green: 0.80, blue: 0.64),
                symbol: Color(red: 0.99, green: 0.86, blue: 0.70),
                primaryText: Color(red: 0.99, green: 0.96, blue: 0.92),
                secondaryText: Color(red: 0.99, green: 0.96, blue: 0.92).opacity(0.7)
            )
        case .midnight:
            WidgetThemePalette(
                backgroundStops: [Color(red: 0.13, green: 0.16, blue: 0.27), Color(red: 0.06, green: 0.07, blue: 0.13)],
                glow: Color(red: 0.80, green: 0.67, blue: 0.41).opacity(0.16),
                accent: Color(red: 0.80, green: 0.67, blue: 0.41),
                symbol: Color(red: 0.80, green: 0.67, blue: 0.41),
                primaryText: Color(red: 0.95, green: 0.94, blue: 0.90),
                secondaryText: Color(red: 0.95, green: 0.94, blue: 0.90).opacity(0.62)
            )
        case .ivoryGold:
            WidgetThemePalette(
                backgroundStops: [Color(red: 0.985, green: 0.965, blue: 0.915), Color(red: 0.945, green: 0.905, blue: 0.80)],
                glow: Color.white.opacity(0.5),
                accent: Color(red: 0.66, green: 0.51, blue: 0.24),
                symbol: Color(red: 0.55, green: 0.16, blue: 0.16),
                primaryText: Color(red: 0.20, green: 0.14, blue: 0.10),
                secondaryText: Color(red: 0.20, green: 0.14, blue: 0.10).opacity(0.6)
            )
        case .kesri:
            WidgetThemePalette(
                backgroundStops: [Color(red: 0.98, green: 0.76, blue: 0.40), Color(red: 0.92, green: 0.55, blue: 0.18)],
                glow: Color.white.opacity(0.25),
                accent: Color(red: 0.45, green: 0.20, blue: 0.05),
                symbol: Color(red: 0.42, green: 0.15, blue: 0.02),
                primaryText: Color(red: 0.24, green: 0.11, blue: 0.03),
                secondaryText: Color(red: 0.24, green: 0.11, blue: 0.03).opacity(0.68)
            )
        case .neela:
            WidgetThemePalette(
                backgroundStops: [Color(red: 0.11, green: 0.18, blue: 0.45), Color(red: 0.04, green: 0.07, blue: 0.22)],
                glow: Color(red: 0.95, green: 0.66, blue: 0.23).opacity(0.12),
                accent: Color(red: 0.95, green: 0.66, blue: 0.23),
                symbol: Color(red: 0.95, green: 0.66, blue: 0.23),
                primaryText: Color(red: 0.93, green: 0.95, blue: 0.99),
                secondaryText: Color(red: 0.93, green: 0.95, blue: 0.99).opacity(0.65)
            )
        case .sarovar:
            WidgetThemePalette(
                backgroundStops: [Color(red: 0.07, green: 0.27, blue: 0.28), Color(red: 0.03, green: 0.14, blue: 0.15)],
                glow: Color(red: 0.85, green: 0.75, blue: 0.50).opacity(0.14),
                accent: Color(red: 0.79, green: 0.70, blue: 0.49),
                symbol: Color(red: 0.79, green: 0.70, blue: 0.49),
                primaryText: Color(red: 0.92, green: 0.96, blue: 0.93),
                secondaryText: Color(red: 0.92, green: 0.96, blue: 0.93).opacity(0.65)
            )
        case .duskRose:
            WidgetThemePalette(
                backgroundStops: [Color(red: 0.955, green: 0.895, blue: 0.885), Color(red: 0.905, green: 0.80, blue: 0.80)],
                glow: Color.white.opacity(0.3),
                accent: Color(red: 0.38, green: 0.20, blue: 0.30),
                symbol: Color(red: 0.38, green: 0.20, blue: 0.30),
                primaryText: Color(red: 0.24, green: 0.16, blue: 0.20),
                secondaryText: Color(red: 0.24, green: 0.16, blue: 0.20).opacity(0.6)
            )
        }
    }
}

struct WidgetThemePalette {
    /// Top-to-bottom gradient stops; a single stop renders as a solid fill.
    let backgroundStops: [Color]
    /// Soft highlight blended over the gradient, anchored at `glowCenter`.
    var glow: Color? = nil
    var glowCenter: UnitPoint = .top
    let accent: Color
    let symbol: Color
    let primaryText: Color
    let secondaryText: Color
}

/// Gurbani display typeface. All are free while `FeatureFlags.purchasesEnabled` is
/// off; with it on, only `.system` and `.notoSerif` are. Every non-system face needs its `.ttf` bundled as an `UIAppFonts`
/// entry in both targets (see project.yml) — iOS ships only one Gurmukhi face
/// (Mukta Mahee), so `.system` renders as that regardless of design.
enum GurbaniFontOption: String, Codable, CaseIterable, Identifiable {
    case system
    case notoSerif = "notoSerifGurmukhi"
    case tiro = "tiroGurmukhi"
    case balooPaaji2
    case muktaMahee

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: "System"
        case .notoSerif: "Noto Serif"
        case .tiro: "Tiro"
        case .balooPaaji2: "Baloo Paaji"
        case .muktaMahee: "Mukta Mahee"
        }
    }

    var isPremium: Bool {
        switch self {
        case .system, .notoSerif: false
        case .tiro, .balooPaaji2, .muktaMahee: FeatureFlags.purchasesEnabled
        }
    }

    private var postScriptName: String? {
        switch self {
        case .system: nil
        case .notoSerif: "NotoSerifGurmukhi-Regular"
        case .tiro: "TiroGurmukhi-Regular"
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

    /// A fixed point size, for widgets that fit text to their box rather than
    /// to Dynamic Type.
    func font(size: CGFloat, weight: Font.Weight = .medium) -> Font {
        guard let postScriptName else {
            return .system(size: size, weight: weight, design: .serif)
        }
        return .custom(postScriptName, fixedSize: size)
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
/// `GurbaniFontOption` (typeface). All are free while `FeatureFlags.purchasesEnabled`
/// is off; with it on, only `.plain` and `.hairline` are. `WidgetBackground` and `WidgetFrame` in Shared draw the
/// actual decoration — this type just carries the choice.
enum WidgetFrameStyle: String, Codable, CaseIterable, Identifiable {
    case plain
    case hairline
    case framed
    case illuminated
    case manuscript

    var id: String { rawValue }

    var title: String {
        switch self {
        case .plain: "None"
        case .hairline: "Hairline"
        case .framed: "Framed"
        case .illuminated: "Illuminated"
        case .manuscript: "Manuscript"
        }
    }

    var isPremium: Bool { FeatureFlags.purchasesEnabled && self != .plain && self != .hairline }
}

/// Horizontal placement of a widget's text. Free.
enum WidgetTextAlignment: String, Codable, CaseIterable, Identifiable {
    case center
    case leading

    var id: String { rawValue }

    var title: String {
        switch self {
        case .center: "Centered"
        case .leading: "Left"
        }
    }

    var horizontal: HorizontalAlignment { self == .center ? .center : .leading }
    var text: TextAlignment { self == .center ? .center : .leading }
    var frame: Alignment { self == .center ? .center : .leading }
}
