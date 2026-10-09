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
}

struct HukamnamaTimelineProvider: AppIntentTimelineProvider {
    typealias Entry = HukamnamaEntry
    typealias Intent = HukamnamaConfigurationIntent

    private let cache = HukamnamaWidgetCache()
    private let storage = SharedStorage.shared

    func placeholder(in context: Context) -> HukamnamaEntry {
        fallbackEntry(at: .now, design: storage.effectiveWidgetDesign)
    }

    func snapshot(
        for configuration: HukamnamaConfigurationIntent,
        in context: Context
    ) async -> HukamnamaEntry {
        entry(at: .now, design: configuration.design.resolved(using: storage))
    }

    func timeline(
        for configuration: HukamnamaConfigurationIntent,
        in context: Context
    ) async -> Timeline<HukamnamaEntry> {
        let now = Date()
        return Timeline(
            entries: [entry(at: now, design: configuration.design.resolved(using: storage))],
            policy: .after(HukamnamaDay.nextBoundary(after: now))
        )
    }

    private func entry(at date: Date, design: WidgetDesign) -> HukamnamaEntry {
        guard let payload = try? cache.read() else {
            return fallbackEntry(at: date, design: design)
        }
        return HukamnamaEntry(
            date: date,
            content: payload.content,
            sourceURL: payload.sourceURL,
            isVerifiedForToday: payload.dateKey == HukamnamaDay.key(for: date),
            displayLanguage: storage.displayLanguage,
            meaning: meaning(from: payload, language: storage.displayLanguage),
            design: design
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
