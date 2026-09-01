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
}

struct HukamnamaTimelineProvider: TimelineProvider {
    private let cache = HukamnamaWidgetCache()
    private let storage = SharedStorage.shared

    func placeholder(in context: Context) -> HukamnamaEntry {
        fallbackEntry(at: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (HukamnamaEntry) -> Void) {
        completion(entry(at: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HukamnamaEntry>) -> Void) {
        let now = Date()
        completion(Timeline(
            entries: [entry(at: now)],
            policy: .after(HukamnamaDay.nextBoundary(after: now))
        ))
    }

    private func entry(at date: Date) -> HukamnamaEntry {
        guard let payload = try? cache.read(),
              payload.dateKey == HukamnamaDay.key(for: date) else {
            return fallbackEntry(at: date)
        }
        return HukamnamaEntry(
            date: date,
            content: payload.content,
            sourceURL: payload.sourceURL,
            isVerifiedForToday: true,
            displayLanguage: storage.displayLanguage,
            meaning: meaning(from: payload, language: storage.displayLanguage),
            colorTheme: storage.effectiveColorTheme,
            fontOption: storage.effectiveFontOption
        )
    }

    private func fallbackEntry(at date: Date) -> HukamnamaEntry {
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
            colorTheme: storage.effectiveColorTheme,
            fontOption: storage.effectiveFontOption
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
            case .accessoryInline:
                Text(entry.isVerifiedForToday ? "ੴ Today’s Hukamnama · Ang \(entry.content.ang ?? 0)" : "ੴ Open NitVaak for today’s Hukamnama")
            case .accessoryRectangular:
                accessoryView
            default:
                homeScreenView
            }
        }
        .widgetURL(entry.sourceURL)
    }

    private var homeScreenView: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("ੴ")
                    .font(.system(.title2, design: .serif))
                    .foregroundStyle(palette.symbol)
                Spacer()
                if entry.isVerifiedForToday {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(palette.symbol)
                        .accessibilityLabel("Verified from SGPC")
                }
            }

            Text(entry.content.gurmukhi)
                .font(entry.fontOption.font(family == .systemSmall ? .body : .title3))
                .foregroundStyle(palette.primaryText)
                .lineSpacing(3)
                .lineLimit(entry.meaning == nil ? (family == .systemSmall ? 5 : 4) : 3)
                .minimumScaleFactor(0.72)

            if let meaning = entry.meaning {
                Text(meaningLabel)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(palette.symbol)
                Text(meaning)
                    .font(.caption)
                    .foregroundStyle(palette.secondaryText)
                    .lineLimit(family == .systemSmall ? 2 : 3)
            }

            Spacer(minLength: 0)

            Text(entry.isVerifiedForToday ? "Today’s Hukamnama · Ang \(entry.content.ang ?? 0) · SGPC" : "Verified content is not cached for today")
                .font(.caption2)
                .foregroundStyle(palette.secondaryText)
                .lineLimit(1)
        }
    }

    private var accessoryView: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(entry.isVerifiedForToday ? "ੴ Today’s Hukamnama" : "ੴ NitVaak")
                .font(.caption.weight(.semibold))
            Text(entry.content.gurmukhi)
                .font(entry.fontOption.font(.caption))
                .lineLimit(entry.meaning == nil ? 2 : 1)
            if let meaning = entry.meaning {
                Text(meaning)
                    .font(.caption2)
                    .lineLimit(1)
            }
        }
    }

    private var meaningLabel: String {
        switch entry.displayLanguage {
        case .gurmukhiOnly: ""
        case .gurmukhiPunjabi: "ਪੰਜਾਬੀ ਵਿਆਖਿਆ · SGPC"
        case .gurmukhiEnglish: "English translation · SGPC"
        }
    }
}

struct HukamnamaWidget: Widget {
    let kind = SharedConstants.hukamnamaWidgetKind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HukamnamaTimelineProvider()) { entry in
            HukamnamaWidgetView(entry: entry)
                .containerBackground(for: .widget) { entry.colorTheme.palette.background }
        }
        .configurationDisplayName("Today’s Hukamnama")
        .description("The verified daily Hukamnama Sahib, matched to NitVaak’s local Gurbani corpus.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryInline, .accessoryRectangular])
    }
}
