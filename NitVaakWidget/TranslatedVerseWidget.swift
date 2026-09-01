import AppIntents
import SwiftUI
import WidgetKit

struct ShortGurbaniEntry: TimelineEntry {
    let date: Date
    let content: ShortGurbani?
    let displayLanguage: DisplayLanguage
    let colorTheme: WidgetColorTheme
    let fontOption: GurbaniFontOption
    let frameStyle: WidgetFrameStyle
}

struct ShortGurbaniTimelineProvider: AppIntentTimelineProvider {
    typealias Entry = ShortGurbaniEntry
    typealias Intent = ShortGurbaniConfigurationIntent

    private let selector = WidgetContentSelector()
    private let storage = SharedStorage.shared

    func placeholder(in context: Context) -> ShortGurbaniEntry {
        entry(at: .now, family: context.family, frequency: .daily)
    }

    func snapshot(
        for configuration: ShortGurbaniConfigurationIntent,
        in context: Context
    ) async -> ShortGurbaniEntry {
        entry(
            at: .now,
            family: context.family,
            frequency: storage.rotationFrequency,
            appearance: configuration.appearance(using: storage)
        )
    }

    func timeline(
        for configuration: ShortGurbaniConfigurationIntent,
        in context: Context
    ) async -> Timeline<ShortGurbaniEntry> {
        let now = Date()
        let frequency = storage.rotationFrequency
        let appearance = configuration.appearance(using: storage)
        var date = now
        var entries: [ShortGurbaniEntry] = []
        for _ in 0..<entryCount(for: frequency) {
            entries.append(entry(
                at: date,
                family: context.family,
                frequency: frequency,
                appearance: appearance
            ))
            date = RotationSchedule.nextBoundary(after: date, frequency: frequency)
        }
        return Timeline(entries: entries, policy: .after(date))
    }

    private func entry(
        at date: Date,
        family: WidgetFamily,
        frequency: RotationFrequency,
        appearance: WidgetAppearance? = nil
    ) -> ShortGurbaniEntry {
        let resolved = appearance ?? WidgetAppearance(
            colorTheme: storage.effectiveColorTheme,
            fontOption: storage.effectiveFontOption,
            frameStyle: storage.effectiveFrameStyle
        )
        return ShortGurbaniEntry(
            date: date,
            content: selector.content(for: family.gurbaniSize, date: date, frequency: frequency),
            displayLanguage: storage.displayLanguage,
            colorTheme: resolved.colorTheme,
            fontOption: resolved.fontOption,
            frameStyle: resolved.frameStyle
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

    private var palette: WidgetThemePalette { entry.colorTheme.palette }

    var body: some View {
        Group {
            if let content = entry.content {
                switch family {
                case .accessoryRectangular: lockScreen(content)
                case .systemSmall: framed { small(content) }
                case .systemMedium: framed { medium(content) }
                default: framed { large(content) }
                }
            } else {
                Text("Open NitVaak to prepare Gurbani").font(.caption).foregroundStyle(.secondary)
            }
        }
        .widgetURL(entry.content?.detailURL)
    }

    private func framed<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        WidgetFrame(style: entry.frameStyle, palette: palette, content: content)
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
            .font(entry.fontOption.font(style, weight: .medium))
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

    private func small(_ content: ShortGurbani) -> some View {
        VStack(alignment: .center, spacing: 6) {
            symbol
            fullGurbani(content, scale: .small)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private func medium(_ content: ShortGurbani) -> some View {
        VStack(alignment: .center, spacing: 8) {
            symbol
            fullGurbani(content, scale: .medium)
            if let translation = meaning(for: content) {
                Text(translation)
                    .font(.caption2)
                    .foregroundStyle(palette.secondaryText)
                    .lineLimit(3)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private func large(_ content: ShortGurbani) -> some View {
        VStack(alignment: .center, spacing: 12) {
            symbol
            fullGurbani(content, scale: .large)
            if let translation = meaning(for: content) {
                Text(translation)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
                    .lineSpacing(3)
                    .lineLimit(6)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private var symbol: some View {
        Text("ੴ")
            .font(entry.fontOption.font(.caption2, weight: .semibold))
            .foregroundStyle(palette.symbol)
            .widgetAccentable()
    }

    private enum HomeWidgetScale { case small, medium, large }

    @ViewBuilder
    private func fullGurbani(_ content: ShortGurbani, scale: HomeWidgetScale) -> some View {
        switch scale {
        case .small:
            ViewThatFits(in: .vertical) {
                fittedText(content, style: .title3)
                fittedText(content, style: .body)
                fittedText(content, style: .callout)
                fittedText(content, style: .footnote)
                fittedText(content, style: .caption)
            }
        case .medium:
            ViewThatFits(in: .vertical) {
                fittedText(content, style: .title2)
                fittedText(content, style: .title3)
                fittedText(content, style: .body)
                fittedText(content, style: .callout)
                fittedText(content, style: .footnote)
            }
        case .large:
            ViewThatFits(in: .vertical) {
                fittedText(content, style: .title)
                fittedText(content, style: .title2)
                fittedText(content, style: .title3)
                fittedText(content, style: .body)
                fittedText(content, style: .callout)
            }
        }
    }

    private func fittedText(_ content: ShortGurbani, style: Font.TextStyle) -> some View {
        Text(content.gurmukhiText)
            .font(entry.fontOption.font(style, weight: .medium))
            .foregroundStyle(palette.primaryText)
            .lineSpacing(3)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .center)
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
                .containerBackground(for: .widget) { entry.colorTheme.palette.background }
        }
        .configurationDisplayName("Short Gurbani")
        .description("A complete one- or two-line Gurbani excerpt, available offline.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular])
    }
}
