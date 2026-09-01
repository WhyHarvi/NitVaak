import Foundation

struct WidgetGurbaniPayload: Codable, Hashable {
    let id: String
    let gurmukhi: String
    let ang: Int?
    let sourceLabel: String?

    static let unavailable = WidgetGurbaniPayload(
        id: "unavailable",
        gurmukhi: "Open NitVaak to prepare Gurbani",
        ang: nil,
        sourceLabel: nil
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

struct HukamnamaWidgetPayload: Codable, Hashable {
    let generatedAt: Date
    let dateKey: String
    let content: WidgetGurbaniPayload
    let sourceURL: URL
    let punjabiExplanation: String?
    let englishTranslation: String?

    init(
        generatedAt: Date,
        dateKey: String,
        content: WidgetGurbaniPayload,
        sourceURL: URL,
        punjabiExplanation: String? = nil,
        englishTranslation: String? = nil
    ) {
        self.generatedAt = generatedAt
        self.dateKey = dateKey
        self.content = content
        self.sourceURL = sourceURL
        self.punjabiExplanation = punjabiExplanation
        self.englishTranslation = englishTranslation
    }
}
