import AppIntents
import WidgetKit

struct NitVaakEntry: TimelineEntry {
    let date: Date
    let content: WidgetGurbaniPayload
    let displayLanguage: DisplayLanguage
    let frequency: RotationFrequency
    let isPrepared: Bool
    let colorTheme: WidgetColorTheme
    let fontOption: GurbaniFontOption
    let frameStyle: WidgetFrameStyle
}

struct NitVaakTimelineProvider: AppIntentTimelineProvider {
    typealias Entry = NitVaakEntry
    typealias Intent = NitVaakConfigurationIntent

    private let cache = WidgetContentCache()
    private let storage = SharedStorage.shared

    func placeholder(in context: Context) -> NitVaakEntry {
        fallbackEntry(date: .now, frequency: .daily)
    }

    func snapshot(for configuration: NitVaakConfigurationIntent, in context: Context) async -> NitVaakEntry {
        let frequency = configuration.frequency.resolved(using: storage)
        let appearance = configuration.appearance(using: storage)
        return preparedEntries(for: frequency, at: .now, appearance: appearance).first
            ?? fallbackEntry(date: .now, frequency: frequency, appearance: appearance)
    }

    func timeline(for configuration: NitVaakConfigurationIntent, in context: Context) async -> Timeline<NitVaakEntry> {
        let now = Date()
        let frequency = configuration.frequency.resolved(using: storage)
        let appearance = configuration.appearance(using: storage)
        let entries = preparedEntries(for: frequency, at: now, appearance: appearance)
        guard !entries.isEmpty else {
            return Timeline(
                entries: [fallbackEntry(date: now, frequency: frequency, appearance: appearance)],
                policy: .after(now.addingTimeInterval(3_600))
            )
        }
        let refresh = RotationSchedule.nextBoundary(after: entries.last?.date ?? now, frequency: frequency)
        return Timeline(entries: entries, policy: .after(refresh))
    }

    private func preparedEntries(
        for frequency: RotationFrequency,
        at date: Date,
        appearance: WidgetAppearance
    ) -> [NitVaakEntry] {
        guard let payload = try? cache.read() else { return [] }
        return payload.entries(for: frequency, at: date).map {
            NitVaakEntry(
                date: $0.date,
                content: $0.content,
                displayLanguage: storage.displayLanguage,
                frequency: frequency,
                isPrepared: true,
                colorTheme: appearance.colorTheme,
                fontOption: appearance.fontOption,
                frameStyle: appearance.frameStyle
            )
        }
    }

    private func fallbackEntry(
        date: Date,
        frequency: RotationFrequency,
        appearance: WidgetAppearance? = nil
    ) -> NitVaakEntry {
        let resolved = appearance ?? WidgetAppearance(
            colorTheme: storage.effectiveColorTheme,
            fontOption: storage.effectiveFontOption,
            frameStyle: storage.effectiveFrameStyle
        )
        return NitVaakEntry(
            date: date,
            content: .unavailable,
            displayLanguage: .gurmukhiOnly,
            frequency: frequency,
            isPrepared: false,
            colorTheme: resolved.colorTheme,
            fontOption: resolved.fontOption,
            frameStyle: resolved.frameStyle
        )
    }
}
