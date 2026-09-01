import AppIntents

enum WidgetThemeChoice: String, AppEnum {
    case useAppSetting, classic, midnight, ivoryGold, duskRose

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Theme")
    static var caseDisplayRepresentations: [WidgetThemeChoice: DisplayRepresentation] = [
        .useAppSetting: "Use App Setting",
        .classic: "Classic",
        .midnight: "Midnight · Premium",
        .ivoryGold: "Ivory & Gold · Premium",
        .duskRose: "Dusk Rose · Premium"
    ]

    func resolved(using storage: SharedStorage) -> WidgetColorTheme {
        let requested: WidgetColorTheme
        switch self {
        case .useAppSetting: return storage.effectiveColorTheme
        case .classic: requested = .classic
        case .midnight: requested = .midnight
        case .ivoryGold: requested = .ivoryGold
        case .duskRose: requested = .duskRose
        }
        return requested.isPremium && !storage.isPremium ? .classic : requested
    }
}

enum WidgetFontChoice: String, AppEnum {
    case useAppSetting, system, balooPaaji2, muktaMahee

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Gurbani Font")
    static var caseDisplayRepresentations: [WidgetFontChoice: DisplayRepresentation] = [
        .useAppSetting: "Use App Setting",
        .system: "System Serif",
        .balooPaaji2: "Baloo Paaji · Premium",
        .muktaMahee: "Mukta Mahee · Premium"
    ]

    func resolved(using storage: SharedStorage) -> GurbaniFontOption {
        let requested: GurbaniFontOption
        switch self {
        case .useAppSetting: return storage.effectiveFontOption
        case .system: requested = .system
        case .balooPaaji2: requested = .balooPaaji2
        case .muktaMahee: requested = .muktaMahee
        }
        return requested.isPremium && !storage.isPremium ? .system : requested
    }
}

enum WidgetFrameChoice: String, AppEnum {
    case useAppSetting, plain, framed, illuminated

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Widget Theme")
    static var caseDisplayRepresentations: [WidgetFrameChoice: DisplayRepresentation] = [
        .useAppSetting: "Use App Setting",
        .plain: "Plain",
        .framed: "Framed · Premium",
        .illuminated: "Illuminated · Premium"
    ]

    func resolved(using storage: SharedStorage) -> WidgetFrameStyle {
        let requested: WidgetFrameStyle
        switch self {
        case .useAppSetting: return storage.effectiveFrameStyle
        case .plain: requested = .plain
        case .framed: requested = .framed
        case .illuminated: requested = .illuminated
        }
        return requested.isPremium && !storage.isPremium ? .plain : requested
    }
}

/// The resolved color, typeface, and frame for a single widget instance —
/// each may come from that widget's own configuration or fall back to the
/// app-wide setting, per `AppearanceWidgetConfiguration.appearance(using:)`.
struct WidgetAppearance {
    let colorTheme: WidgetColorTheme
    let fontOption: GurbaniFontOption
    let frameStyle: WidgetFrameStyle
}

protocol AppearanceWidgetConfiguration {
    var theme: WidgetThemeChoice { get }
    var font: WidgetFontChoice { get }
    var frame: WidgetFrameChoice { get }
}

extension AppearanceWidgetConfiguration {
    func appearance(using storage: SharedStorage) -> WidgetAppearance {
        WidgetAppearance(
            colorTheme: theme.resolved(using: storage),
            fontOption: font.resolved(using: storage),
            frameStyle: frame.resolved(using: storage)
        )
    }
}

enum WidgetFrequency: String, AppEnum {
    case useAppSetting, hourly, everyThreeHours, daily

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Rotation")
    static var caseDisplayRepresentations: [WidgetFrequency: DisplayRepresentation] = [
        .useAppSetting: "Use App Setting",
        .hourly: "Hourly",
        .everyThreeHours: "Every 3 Hours",
        .daily: "Daily"
    ]

    func resolved(using storage: SharedStorage) -> RotationFrequency {
        switch self {
        case .useAppSetting: storage.rotationFrequency
        case .hourly: .hourly
        case .everyThreeHours: .everyThreeHours
        case .daily: .daily
        }
    }
}

struct NitVaakConfigurationIntent: WidgetConfigurationIntent, AppearanceWidgetConfiguration {
    static var title: LocalizedStringResource = "NitVaak Settings"
    static var description = IntentDescription("Customize this NitVaak widget.")

    @Parameter(title: "Rotation", default: .useAppSetting)
    var frequency: WidgetFrequency
    @Parameter(title: "Theme", default: .useAppSetting)
    var theme: WidgetThemeChoice
    @Parameter(title: "Gurbani Font", default: .useAppSetting)
    var font: WidgetFontChoice
    @Parameter(title: "Widget Theme", default: .useAppSetting)
    var frame: WidgetFrameChoice

    static var parameterSummary: some ParameterSummary {
        Summary("Rotate \(\.$frequency), theme \(\.$theme), font \(\.$font), widget theme \(\.$frame)")
    }
}

struct ShortGurbaniConfigurationIntent: WidgetConfigurationIntent, AppearanceWidgetConfiguration {
    static var title: LocalizedStringResource = "Short Gurbani Settings"
    static var description = IntentDescription("Customize this Short Gurbani widget.")

    @Parameter(title: "Theme", default: .useAppSetting)
    var theme: WidgetThemeChoice
    @Parameter(title: "Gurbani Font", default: .useAppSetting)
    var font: WidgetFontChoice
    @Parameter(title: "Widget Theme", default: .useAppSetting)
    var frame: WidgetFrameChoice

    static var parameterSummary: some ParameterSummary {
        Summary("Theme \(\.$theme), font \(\.$font), widget theme \(\.$frame)")
    }
}

struct HukamnamaConfigurationIntent: WidgetConfigurationIntent, AppearanceWidgetConfiguration {
    static var title: LocalizedStringResource = "Hukamnama Settings"
    static var description = IntentDescription("Customize this Hukamnama Sahib widget.")

    @Parameter(title: "Theme", default: .useAppSetting)
    var theme: WidgetThemeChoice
    @Parameter(title: "Gurbani Font", default: .useAppSetting)
    var font: WidgetFontChoice
    @Parameter(title: "Widget Theme", default: .useAppSetting)
    var frame: WidgetFrameChoice

    static var parameterSummary: some ParameterSummary {
        Summary("Theme \(\.$theme), font \(\.$font), widget theme \(\.$frame)")
    }
}
