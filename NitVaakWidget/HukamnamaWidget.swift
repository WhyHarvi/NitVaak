import AppIntents
import SwiftUI
import WidgetKit

struct HukamnamaEntry: TimelineEntry {
    let date: Date
    let content: WidgetGurbaniPayload
    let sourceURL: URL?
    let isVerifiedForToday: Bool
    let displayLanguage: DisplayLanguage
    let meaning: String?
    let colorTheme: WidgetColorTheme
    let fontOption: GurbaniFontOption
    let frameStyle: WidgetFrameStyle
}

struct HukamnamaTimelineProvider: AppIntentTimelineProvider {
    typealias Entry = HukamnamaEntry
    typealias Intent = HukamnamaConfigurationIntent

    private let cache = HukamnamaWidgetCache()
    private let storage = SharedStorage.shared

    func placeholder(in context: Context) -> HukamnamaEntry {
        fallbackEntry(at: .now)
    }

    func snapshot(
        for configuration: HukamnamaConfigurationIntent,
        in context: Context
    ) async -> HukamnamaEntry {
        entry(at: .now, appearance: configuration.appearance(using: storage))
    }

    func timeline(
        for configuration: HukamnamaConfigurationIntent,
        in context: Context
    ) async -> Timeline<HukamnamaEntry> {
        let now = Date()
        return Timeline(
            entries: [entry(at: now, appearance: configuration.appearance(using: storage))],
            policy: .after(HukamnamaDay.nextBoundary(after: now))
        )
    }

    private func entry(
        at date: Date,
        appearance: WidgetAppearance? = nil
    ) -> HukamnamaEntry {
        let resolved = appearance ?? WidgetAppearance(
            colorTheme: storage.effectiveColorTheme,
            fontOption: storage.effectiveFontOption,
            frameStyle: storage.effectiveFrameStyle
        )
        guard let payload = try? cache.read() else {
            return fallbackEntry(at: date, appearance: resolved)
        }
        return HukamnamaEntry(
            date: date,
            content: payload.content,
            sourceURL: payload.sourceURL,
            isVerifiedForToday: payload.dateKey == HukamnamaDay.key(for: date),
            displayLanguage: storage.displayLanguage,
            meaning: meaning(from: payload, language: storage.displayLanguage),
            colorTheme: resolved.colorTheme,
            fontOption: resolved.fontOption,
            frameStyle: resolved.frameStyle
        )
    }

    private func fallbackEntry(
        at date: Date,
        appearance: WidgetAppearance? = nil
    ) -> HukamnamaEntry {
        let resolved = appearance ?? WidgetAppearance(
            colorTheme: storage.effectiveColorTheme,
            fontOption: storage.effectiveFontOption,
            frameStyle: storage.effectiveFrameStyle
        )
        return HukamnamaEntry(
            date: date,
            content: WidgetGurbaniPayload(
                id: "hukamnama-unavailable",
                gurmukhi: "Open NitVaak to load today’s Hukamnama",
                ang: nil,
                sourceLabel: nil
            ),
            sourceURL: nil,
            isVerifiedForToday: false,
            displayLanguage: .gurmukhiOnly,
            meaning: nil,
            colorTheme: resolved.colorTheme,
            fontOption: resolved.fontOption,
            frameStyle: resolved.frameStyle
        )
    }

    private func meaning(from payload: HukamnamaWidgetPayload, language: DisplayLanguage) -> String? {
        switch language {
        case .gurmukhiOnly: nil
        case .gurmukhiPunjabi: payload.punjabiExplanation
        case .gurmukhiEnglish: payload.englishTranslation
        }
    }
}

struct HukamnamaWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: HukamnamaEntry

    private var palette: WidgetThemePalette { entry.colorTheme.palette }

    var body: some View {
        Group {
            switch family {
            case .systemLarge:
                framed { largeWidget }
            default:
                framed { mediumWidget }
            }
        }
        .widgetURL(entry.sourceURL)
    }

    private func framed<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        WidgetFrame(style: entry.frameStyle, palette: palette, content: content)
    }

    private var mediumWidget: some View {
        VStack(alignment: .center, spacing: 8) {
            signature
            completeText(
                entry.content.gurmukhi,
                styles: [.title2, .title3, .body, .callout, .footnote, .caption]
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private var largeWidget: some View {
        VStack(alignment: .center, spacing: 12) {
            signature
            completeText(
                entry.content.largeGurmukhi ?? entry.content.gurmukhi,
                styles: [.title2, .title3, .body, .callout, .footnote, .caption]
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private var signature: some View {
        Text("ੴ")
            .font(entry.fontOption.font(.caption2, weight: .semibold))
            .foregroundStyle(palette.symbol)
            .widgetAccentable()
    }

    private func completeText(_ text: String, styles: [Font.TextStyle]) -> some View {
        ViewThatFits(in: .vertical) {
            if styles.contains(.title2) { fittedText(text, style: .title2) }
            if styles.contains(.title3) { fittedText(text, style: .title3) }
            if styles.contains(.body) { fittedText(text, style: .body) }
            if styles.contains(.callout) { fittedText(text, style: .callout) }
            if styles.contains(.footnote) { fittedText(text, style: .footnote) }
            fittedText(text, style: .caption)
        }
    }

    private func fittedText(_ text: String, style: Font.TextStyle) -> some View {
        Text(text)
            .font(entry.fontOption.font(style, weight: .medium))
            .foregroundStyle(palette.primaryText)
            .lineSpacing(3)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .center)
    }
}

struct HukamnamaWidget: Widget {
    let kind = SharedConstants.hukamnamaWidgetKind

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: HukamnamaConfigurationIntent.self,
            provider: HukamnamaTimelineProvider()
        ) { entry in
            HukamnamaWidgetView(entry: entry)
                .containerBackground(for: .widget) { entry.colorTheme.palette.background }
        }
        .configurationDisplayName("Today’s Hukamnama")
        .description("The verified daily Hukamnama Sahib, matched to NitVaak’s local Gurbani corpus.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}
