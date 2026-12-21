import Foundation

struct WidgetGurbaniPayload: Codable, Hashable {
    let id: String
    let gurmukhi: String
    let ang: Int?
    let sourceLabel: String?
    let punjabiMeaning: String?
    let englishMeaning: String?
    let largeGurmukhi: String?
    let largePunjabiMeaning: String?
    let largeEnglishMeaning: String?

    init(
        id: String,
        gurmukhi: String,
        ang: Int?,
        sourceLabel: String?,
        punjabiMeaning: String? = nil,
        englishMeaning: String? = nil,
        largeGurmukhi: String? = nil,
        largePunjabiMeaning: String? = nil,
        largeEnglishMeaning: String? = nil
    ) {
        self.id = id
        self.gurmukhi = gurmukhi
        self.ang = ang
        self.sourceLabel = sourceLabel
        self.punjabiMeaning = punjabiMeaning
        self.englishMeaning = englishMeaning
        self.largeGurmukhi = largeGurmukhi
        self.largePunjabiMeaning = largePunjabiMeaning
        self.largeEnglishMeaning = largeEnglishMeaning
    }

    static let unavailable = WidgetGurbaniPayload(
        id: "unavailable",
        gurmukhi: "Open NitVaak to prepare Gurbani",
        ang: nil,
        sourceLabel: nil,
        punjabiMeaning: nil,
        englishMeaning: nil
    )
}

struct WidgetTimelineEntryPayload: Codable, Hashable {
    let date: Date
    let frequency: RotationFrequency
    let content: WidgetGurbaniPayload
}

struct WidgetTimelinePayload: Codable, Hashable {
    let generatedAt: Date
    let entries: [WidgetTimelineEntryPayload]

    init(generatedAt: Date, entries: [WidgetTimelineEntryPayload]) {
        self.generatedAt = generatedAt
        self.entries = entries.sorted { $0.date < $1.date }
    }

    func entries(for frequency: RotationFrequency, at date: Date) -> [WidgetTimelineEntryPayload] {
        let matching = entries.filter { $0.frequency == frequency }
        guard let current = matching.last(where: { $0.date <= date }) else {
            return matching.filter { $0.date > date }
        }
        return [current] + matching.filter { $0.date > date }
    }
}

struct TranslatedVerseWidgetPayload: Codable, Hashable {
    let generatedAt: Date
    let content: WidgetGurbaniPayload
    let punjabiMeaning: String?
    let englishMeaning: String?
}

struct HukamnamaWidgetPayload: Codable, Hashable {
    let generatedAt: Date
    let dateKey: String
    let content: WidgetGurbaniPayload
    let sourceURL: URL
    let punjabiExplanation: String?
    let englishTranslation: String?
    /// Consecutive lines from the start of the Hukamnama, after its heading. Nil in
    /// a cache written before the compact widget existed.
    let openingLines: [String]?

    init(
        generatedAt: Date,
        dateKey: String,
        content: WidgetGurbaniPayload,
        sourceURL: URL,
        punjabiExplanation: String? = nil,
        englishTranslation: String? = nil,
        openingLines: [String]? = nil
    ) {
        self.generatedAt = generatedAt
        self.dateKey = dateKey
        self.content = content
        self.sourceURL = sourceURL
        self.punjabiExplanation = punjabiExplanation
        self.englishTranslation = englishTranslation
        self.openingLines = openingLines
    }

    /// What the compact widget shows. An older cache falls back to the excerpt it
    /// does have, without ੴ lines because the widget shows its own.
    var compactLines: [String] {
        if let openingLines, !openingLines.isEmpty { return openingLines }
        let excerpt = (content.largeGurmukhi ?? content.gurmukhi)
            .components(separatedBy: "\n")
            .filter { !$0.isEmpty && !$0.hasPrefix("ੴ") }
        return excerpt.isEmpty ? [content.gurmukhi] : excerpt
    }
}
