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
        return preparedEntries(for: frequency, at: .now).first ?? fallbackEntry(date: .now, frequency: frequency)
    }

    func timeline(for configuration: NitVaakConfigurationIntent, in context: Context) async -> Timeline<NitVaakEntry> {
        let now = Date()
        let frequency = configuration.frequency.resolved(using: storage)
        let entries = preparedEntries(for: frequency, at: now)
        guard !entries.isEmpty else {
            return Timeline(entries: [fallbackEntry(date: now, frequency: frequency)], policy: .after(now.addingTimeInterval(3_600)))
        }
        let refresh = RotationSchedule.nextBoundary(after: entries.last?.date ?? now, frequency: frequency)
        return Timeline(entries: entries, policy: .after(refresh))
    }

    private func preparedEntries(for frequency: RotationFrequency, at date: Date) -> [NitVaakEntry] {
        guard let payload = try? cache.read() else { return [] }
        return payload.entries(for: frequency, at: date).map {
            NitVaakEntry(
                date: $0.date,
                content: $0.content,
                displayLanguage: storage.displayLanguage,
                frequency: frequency,
                isPrepared: true,
                colorTheme: storage.effectiveColorTheme,
                fontOption: storage.effectiveFontOption
            )
        }
    }

    private func fallbackEntry(date: Date, frequency: RotationFrequency) -> NitVaakEntry {
        NitVaakEntry(
            date: date,
            content: .unavailable,
            displayLanguage: .gurmukhiOnly,
            frequency: frequency,
            isPrepared: false,
            colorTheme: storage.effectiveColorTheme,
            fontOption: storage.effectiveFontOption
        )
    }
}

