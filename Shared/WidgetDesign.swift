import Foundation

/// Switch for in-app purchases. Off: every design, typeface and frame is free and
/// no payment screen is shown. Turning it on (add `PURCHASES_ENABLED` to
/// SWIFT_ACTIVE_COMPILATION_CONDITIONS for the app, widget and test targets in
/// project.yml, then rerun xcodegen) locks the former Premium options again,
/// including for people already using them for free.
enum FeatureFlags {
    #if PURCHASES_ENABLED
    static let purchasesEnabled = true
    #else
    static let purchasesEnabled = false
    #endif
}

/// Everything that decides how a Home Screen widget looks. The app-wide design is
/// edited in Widget Studio and stored in `SharedStorage.widgetDesign`; every widget
/// whose Design is "My Studio Design" renders it.
struct WidgetDesign: Codable, Hashable {
    var colorTheme: WidgetColorTheme = .classic
    var fontOption: GurbaniFontOption = .system
    var frameStyle: WidgetFrameStyle = .plain
    var alignment: WidgetTextAlignment = .center
    var showsSymbol = true
    var showsReference = false

    static let standard = WidgetDesign()

    var requiresPremium: Bool {
        colorTheme.isPremium || fontOption.isPremium || frameStyle.isPremium
    }

    /// The design as it should actually render: premium parts fall back to their
    /// free defaults when the entitlement is missing or has lapsed. Layout
    /// choices (alignment, symbol, reference) are free and always kept.
    func available(isPremium: Bool) -> WidgetDesign {
        guard !isPremium else { return self }
        var design = self
        if design.colorTheme.isPremium { design.colorTheme = .classic }
        if design.fontOption.isPremium { design.fontOption = .system }
        if design.frameStyle.isPremium { design.frameStyle = .plain }
        return design
    }
}

extension WidgetDesign {
    /// Tolerates missing keys and unknown raw values so a design saved by a newer
    /// build never fails to decode — each unreadable field falls back to standard.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        func value<T: RawRepresentable>(_ key: CodingKeys, _ fallback: T) -> T where T.RawValue == String {
            guard let raw = try? container.decodeIfPresent(String.self, forKey: key) else { return fallback }
            return T(rawValue: raw) ?? fallback
        }
        let standard = WidgetDesign.standard
        colorTheme = value(.colorTheme, standard.colorTheme)
        fontOption = value(.fontOption, standard.fontOption)
        frameStyle = value(.frameStyle, standard.frameStyle)
        alignment = value(.alignment, standard.alignment)
        showsSymbol = (try? container.decodeIfPresent(Bool.self, forKey: .showsSymbol)) ?? standard.showsSymbol
        showsReference = (try? container.decodeIfPresent(Bool.self, forKey: .showsReference)) ?? standard.showsReference
    }
}

/// Curated, one-tap designs shown in Widget Studio and offered per widget in
/// Edit Widget → Design. Raw values must match `WidgetDesignChoice`.
enum WidgetDesignPreset: String, CaseIterable, Identifiable {
    case classic
    case paper
    case quiet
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
        case .quiet: "Quiet"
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

    var tagline: String {
        switch self {
        case .classic: "Warm sand, follows dark mode"
        case .paper: "Crisp ink on paper"
        case .quiet: "Just the words, left-aligned"
        case .darbar: "Gold on deep maroon"
        case .amritVela: "The glow before dawn"
        case .midnight: "Night sky, gold border"
        case .ivoryGold: "Gutka page, gilded"
        case .kesri: "Warm saffron"
        case .neela: "Royal blue and saffron"
        case .sarovar: "Still water at dusk"
        case .duskRose: "Soft rose, illuminated"
        }
    }

    var design: WidgetDesign {
        switch self {
        case .classic:
            .standard
        case .paper:
            WidgetDesign(colorTheme: .paper, fontOption: .notoSerif, frameStyle: .hairline, showsReference: true)
        case .quiet:
            WidgetDesign(fontOption: .notoSerif, alignment: .leading, showsSymbol: false, showsReference: true)
        case .darbar:
            WidgetDesign(colorTheme: .darbar, fontOption: .tiro, frameStyle: .illuminated, showsReference: true)
        case .amritVela:
            WidgetDesign(colorTheme: .amritVela, fontOption: .notoSerif, frameStyle: .hairline, showsReference: true)
        case .midnight:
            WidgetDesign(colorTheme: .midnight, fontOption: .tiro, frameStyle: .manuscript)
        case .ivoryGold:
            WidgetDesign(colorTheme: .ivoryGold, fontOption: .tiro, frameStyle: .manuscript, showsReference: true)
        case .kesri:
            WidgetDesign(colorTheme: .kesri, fontOption: .balooPaaji2, frameStyle: .framed)
        case .neela:
            WidgetDesign(colorTheme: .neela, fontOption: .notoSerif, frameStyle: .framed, alignment: .leading, showsReference: true)
        case .sarovar:
            WidgetDesign(colorTheme: .sarovar, fontOption: .notoSerif, frameStyle: .hairline, alignment: .leading, showsSymbol: false, showsReference: true)
        case .duskRose:
            WidgetDesign(colorTheme: .duskRose, fontOption: .muktaMahee, frameStyle: .illuminated)
        }
    }

    var isPremium: Bool { design.requiresPremium }

    /// The preset a design exactly matches, or nil for a hand-tuned design.
    static func matching(_ design: WidgetDesign) -> WidgetDesignPreset? {
        allCases.first { $0.design == design }
    }
}
