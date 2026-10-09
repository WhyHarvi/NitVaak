import AppIntents
import SwiftUI
import WidgetKit

struct ShortGurbaniEntry: TimelineEntry {
    let date: Date
    let content: ShortGurbani?
    let displayLanguage: DisplayLanguage
    let design: WidgetDesign
}

struct ShortGurbaniTimelineProvider: AppIntentTimelineProvider {
    typealias Entry = ShortGurbaniEntry
    typealias Intent = ShortGurbaniConfigurationIntent

    private let selector = WidgetContentSelector()
    private let storage = SharedStorage.shared

    func placeholder(in context: Context) -> ShortGurbaniEntry {
        entry(at: .now, family: context.family, frequency: .daily, design: storage.effectiveWidgetDesign)
    }

    func snapshot(
        for configuration: ShortGurbaniConfigurationIntent,
        in context: Context
    ) async -> ShortGurbaniEntry {
        entry(
            at: .now,
            family: context.family,
            frequency: storage.rotationFrequency,
            design: configuration.design.resolved(using: storage)
        )
    }

    func timeline(
        for configuration: ShortGurbaniConfigurationIntent,
        in context: Context
    ) async -> Timeline<ShortGurbaniEntry> {
        let now = Date()
        let frequency = storage.rotationFrequency
        let design = configuration.design.resolved(using: storage)
        var date = now
        var entries: [ShortGurbaniEntry] = []
        for _ in 0..<entryCount(for: frequency) {
            entries.append(entry(
                at: date,
                family: context.family,
                frequency: frequency,
                design: design
            ))
            date = RotationSchedule.nextBoundary(after: date, frequency: frequency)
        }
        return Timeline(entries: entries, policy: .after(date))
    }

    private func entry(
        at date: Date,
        family: WidgetFamily,
        frequency: RotationFrequency,
        design: WidgetDesign
    ) -> ShortGurbaniEntry {
        ShortGurbaniEntry(
            date: date,
            content: selector.content(for: family.gurbaniSize, date: date, frequency: frequency),
            displayLanguage: storage.displayLanguage,
            design: design
        )
    }

    private func entryCount(for frequency: RotationFrequency) -> Int {
        switch frequency {
        case .hourly: 25
        case .everyThreeHours: 17
        case .daily: 8
        }
    }
}

private extension WidgetFamily {
    var gurbaniSize: GurbaniWidgetSize {
        switch self {
        case .accessoryInline, .accessoryRectangular, .accessoryCircular: .lockScreen
        case .systemSmall: .small
        case .systemMedium: .medium
        default: .large
        }
    }
}

struct ShortGurbaniWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ShortGurbaniEntry

    var body: some View {
        Group {
            if let content = entry.content {
                switch family {
                case .accessoryRectangular: lockScreen(content)
                case .systemSmall: face(content, size: .small)
                case .systemMedium: face(content, size: .medium)
                default: face(content, size: .large)
                }
            } else {
                Text("Open NitVaak to prepare Gurbani").font(.caption).foregroundStyle(.secondary)
            }
        }
        .widgetURL(entry.content?.detailURL)
    }

    private func face(_ content: ShortGurbani, size: WidgetFaceSize) -> some View {
        WidgetVerseFace(
            design: entry.design,
            size: size,
            gurmukhi: content.gurmukhiText,
            meaning: meaning(for: content),
            reference: content.ang.map { "Ang \($0)" }
        )
    }

    private func lockScreen(_ content: ShortGurbani) -> some View {
        ViewThatFits(in: [.horizontal, .vertical]) {
            if lockScreenLineCount(for: content) == 2 {
                fittedLockScreenText(content, style: .title2)
                fittedLockScreenText(content, style: .title3)
            }
            fittedLockScreenText(content, style: .headline)
            fittedLockScreenText(content, style: .body)
            fittedLockScreenText(content, style: .callout)
            fittedLockScreenText(content, style: .footnote)
            fittedLockScreenText(content, style: .caption)
        }
    }

    private func fittedLockScreenText(
        _ content: ShortGurbani,
        style: Font.TextStyle
    ) -> some View {
        Text(lockScreenText(for: content))
            .font(entry.design.fontOption.font(style, weight: .medium))
            .lineSpacing(lockScreenLineCount(for: content) == 2 ? 2 : 0)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private func lockScreenText(for content: ShortGurbani) -> String {
        if content.gurmukhi.count == 1,
           let separator = content.gurmukhiText.firstIndex(of: ";") {
            let first = content.gurmukhiText[..<separator]
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let second = content.gurmukhiText[content.gurmukhiText.index(after: separator)...]
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !first.isEmpty, !second.isEmpty {
                return "\(first)\n\(second)"
            }
        }
        return content.gurmukhiText
    }

    private func lockScreenLineCount(for content: ShortGurbani) -> Int {
        lockScreenText(for: content).split(separator: "\n", omittingEmptySubsequences: true).count
    }

    private func meaning(for content: ShortGurbani) -> String? {
        switch entry.displayLanguage {
        case .gurmukhiOnly: nil
        case .gurmukhiPunjabi: content.punjabiTranslation
        case .gurmukhiEnglish: content.translation
        }
    }
}

struct TranslatedVerseWidget: Widget {
    let kind = SharedConstants.translatedVerseWidgetKind

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: ShortGurbaniConfigurationIntent.self,
            provider: ShortGurbaniTimelineProvider()
        ) { entry in
            ShortGurbaniWidgetView(entry: entry)
                .containerBackground(for: .widget) { WidgetBackground(design: entry.design) }
        }
        .configurationDisplayName("Short Gurbani")
        .description("A complete one- or two-line Gurbani excerpt, available offline.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular])
    }
}
