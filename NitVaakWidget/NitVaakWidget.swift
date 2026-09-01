import AppIntents
import SwiftUI
import WidgetKit

struct NitVaakWidget: Widget {
    let kind = SharedConstants.widgetKind

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: NitVaakConfigurationIntent.self, provider: NitVaakTimelineProvider()) { entry in
            NitVaakWidgetView(entry: entry)
                .containerBackground(for: .widget) { entry.colorTheme.palette.background }
        }
        .configurationDisplayName("NitVaak")
        .description("Keep Gurbani visible throughout your day.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryInline, .accessoryRectangular])
    }
}

struct NitVaakConfigurationIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "NitVaak Settings"
    static var description = IntentDescription("Choose how often this widget rotates.")

    @Parameter(title: "Rotation", default: .useAppSetting)
    var frequency: WidgetFrequency
}

enum WidgetFrequency: String, AppEnum {
    case useAppSetting
    case hourly
    case everyThreeHours
    case daily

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

