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
    let design: WidgetDesign
    /// For the compact widget; empty until a Hukamnama has been loaded.
    var openingLines: [String] = []
    var hukamnamaDate: Date? = nil
}

struct HukamnamaTimelineProvider: AppIntentTimelineProvider {
    typealias Entry = HukamnamaEntry
    typealias Intent = HukamnamaConfigurationIntent

    private let cache = HukamnamaWidgetCache()
    private let storage = SharedStorage.shared
    private let updater = HukamnamaWidgetUpdater(extensionBundle: .main)

    func placeholder(in context: Context) -> HukamnamaEntry {
        fallbackEntry(at: .now, design: storage.effectiveWidgetDesign)
    }

    func snapshot(
        for configuration: HukamnamaConfigurationIntent,
        in context: Context
    ) async -> HukamnamaEntry {
        entry(at: .now, payload: try? cache.read(), design: configuration.design.resolved(using: storage))
    }

    func timeline(
        for configuration: HukamnamaConfigurationIntent,
        in context: Context
    ) async -> Timeline<HukamnamaEntry> {
        let now = Date()
        let design = configuration.design.resolved(using: storage)
        let payload = await updater.update(try? cache.read(), cache: cache, now: now)
        let hasToday = payload?.dateKey == HukamnamaDay.key(for: now)
        var entries = [entry(at: now, payload: payload, design: design)]
        if hasToday {
            // From midnight in Amritsar this is no longer today's Hukamnama.
            entries.append(entry(at: HukamnamaDay.nextBoundary(after: now), payload: payload, design: design))
        }
        return Timeline(
            entries: entries,
            policy: .after(HukamnamaRefreshSchedule.nextCheck(after: now, hasToday: hasToday))
        )
    }

    private func entry(at date: Date, payload: HukamnamaWidgetPayload?, design: WidgetDesign) -> HukamnamaEntry {
        guard let payload else {
            return fallbackEntry(at: date, design: design)
        }
        return HukamnamaEntry(
            date: date,
            content: payload.content,
            sourceURL: payload.sourceURL,
            isVerifiedForToday: payload.dateKey == HukamnamaDay.key(for: date),
            displayLanguage: storage.displayLanguage,
            meaning: meaning(from: payload, language: storage.displayLanguage),
            design: design,
            openingLines: payload.compactLines,
            hukamnamaDate: HukamnamaDay.date(from: payload.dateKey)
        )
    }

    private func fallbackEntry(at date: Date, design: WidgetDesign) -> HukamnamaEntry {
        HukamnamaEntry(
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
            design: design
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

    var body: some View {
        Group {
            switch family {
            case .systemLarge:
                face(.large, text: entry.content.largeGurmukhi ?? entry.content.gurmukhi)
            default:
                face(.medium, text: entry.content.gurmukhi)
            }
        }
        .widgetURL(entry.sourceURL)
    }

    private func face(_ size: WidgetFaceSize, text: String) -> some View {
        WidgetVerseFace(
            design: entry.design,
            size: size,
            gurmukhi: text,
            reference: entry.content.ang.map { "Ang \($0)" },
            eyebrow: entry.sourceURL == nil ? nil : (entry.isVerifiedForToday ? "Today’s Hukamnama" : "Hukamnama Sahib")
        )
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
                .containerBackground(for: .widget) { WidgetBackground(design: entry.design) }
        }
        .configurationDisplayName("Today’s Hukamnama")
        .description("The verified daily Hukamnama Sahib, matched to NitVaak’s local Gurbani corpus.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}
