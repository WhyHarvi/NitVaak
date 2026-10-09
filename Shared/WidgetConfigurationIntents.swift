import AppIntents

/// Per-widget design, chosen in Edit Widget. `.studio` follows the app-wide
/// design from Widget Studio; every other case pins one `WidgetDesignPreset`
/// (raw values must match). Display strings are literals because App Intents
/// metadata is extracted at build time.
enum WidgetDesignChoice: String, AppEnum {
    case studio, classic, paper, quiet, darbar, amritVela, midnight, ivoryGold, kesri, neela, sarovar, duskRose

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Design")
    static var caseDisplayRepresentations: [WidgetDesignChoice: DisplayRepresentation] = [
        .studio: "My Studio Design",
        .classic: "Classic",
        .paper: "Paper",
        .quiet: "Quiet",
        .darbar: "Darbar · Premium",
        .amritVela: "Amrit Vela · Premium",
        .midnight: "Midnight · Premium",
        .ivoryGold: "Ivory & Gold · Premium",
        .kesri: "Kesri · Premium",
        .neela: "Neela · Premium",
        .sarovar: "Sarovar · Premium",
        .duskRose: "Dusk Rose · Premium"
    ]

    var preset: WidgetDesignPreset? { WidgetDesignPreset(rawValue: rawValue) }

    func resolved(using storage: SharedStorage) -> WidgetDesign {
        guard let preset else { return storage.effectiveWidgetDesign }
        return preset.design.available(isPremium: storage.isPremium)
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

struct NitVaakConfigurationIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "NitVaak Settings"
    static var description = IntentDescription("Customize this NitVaak widget.")

    @Parameter(title: "Rotation", default: .useAppSetting)
    var frequency: WidgetFrequency
    @Parameter(title: "Design", default: .studio)
    var design: WidgetDesignChoice

    static var parameterSummary: some ParameterSummary {
        Summary("Rotate \(\.$frequency), design \(\.$design)")
    }
}

struct ShortGurbaniConfigurationIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Short Gurbani Settings"
    static var description = IntentDescription("Customize this Short Gurbani widget.")

    @Parameter(title: "Design", default: .studio)
    var design: WidgetDesignChoice

    static var parameterSummary: some ParameterSummary {
        Summary("Design \(\.$design)")
    }
}

struct HukamnamaConfigurationIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Hukamnama Settings"
    static var description = IntentDescription("Customize this Hukamnama Sahib widget.")

    @Parameter(title: "Design", default: .studio)
    var design: WidgetDesignChoice

    static var parameterSummary: some ParameterSummary {
        Summary("Design \(\.$design)")
    }
}
