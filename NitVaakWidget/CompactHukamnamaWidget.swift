import SwiftUI
import WidgetKit

struct CompactHukamnamaWidget: Widget {
    let kind = SharedConstants.compactHukamnamaWidgetKind

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: HukamnamaConfigurationIntent.self,
            provider: HukamnamaTimelineProvider()
        ) { entry in
            CompactHukamnamaWidgetView(entry: entry)
                .containerBackground(for: .widget) { WidgetBackground(design: entry.design) }
        }
        .configurationDisplayName("Compact Hukamnama")
        .description("The opening lines of the daily Hukamnama Sahib, with its Ang and date, in a smaller widget.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct CompactHukamnamaWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: HukamnamaEntry

    var body: some View {
        CompactHukamnamaFace(
            design: entry.design,
            size: family == .systemSmall ? .small : .medium,
            lines: entry.openingLines,
            ang: entry.content.ang,
            date: entry.hukamnamaDate,
            message: entry.sourceURL == nil ? entry.content.gurmukhi : nil
        )
        .widgetURL(SharedConstants.hukamnamaLink)
    }
}
