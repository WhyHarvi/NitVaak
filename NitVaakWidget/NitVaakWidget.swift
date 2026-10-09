import AppIntents
import SwiftUI
import WidgetKit

struct NitVaakWidget: Widget {
    let kind = SharedConstants.widgetKind

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: NitVaakConfigurationIntent.self, provider: NitVaakTimelineProvider()) { entry in
            NitVaakWidgetView(entry: entry)
                .containerBackground(for: .widget) { WidgetBackground(design: entry.design) }
        }
        .configurationDisplayName("NitVaak")
        .description("Keep Gurbani visible throughout your day.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryRectangular])
    }
}
