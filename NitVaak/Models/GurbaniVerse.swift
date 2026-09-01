import Foundation

/// A presentation adapter that preserves the MVP view API while its content comes from a verified Shabad.
struct GurbaniVerse: Identifiable, Hashable {
    let id: String
    let gurmukhi: String
    let punjabiMeaning: String?
    let englishMeaning: String?
    let ang: Int?
    let raagOrSection: String?
    let source: String?

    init(
        shabad: GurbaniShabad,
        punjabiMeaning: String? = nil,
        englishMeaning: String? = nil
    ) {
        id = shabad.id
        gurmukhi = shabad.lines.map(\.gurmukhi).joined(separator: "\n")
        self.punjabiMeaning = punjabiMeaning ?? Self.joinedMeaning(shabad.lines.compactMap(\.punjabiTranslation))
        self.englishMeaning = englishMeaning ?? Self.joinedMeaning(shabad.lines.compactMap(\.englishTranslation))
        ang = shabad.ang
        raagOrSection = shabad.section
        source = [shabad.source, shabad.writer].compactMap { $0 }.joined(separator: " · ")
    }

    private static func joinedMeaning(_ lines: [String]) -> String? {
        let text = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    /// For standalone verses that don't come from a resolved `GurbaniShabad`
    /// (e.g. a bundled, pre-translated excerpt) — see `CuratedVerseRepository`.
    init(
        id: String,
        gurmukhi: String,
        punjabiMeaning: String?,
        englishMeaning: String?,
        ang: Int?,
        raagOrSection: String?,
        source: String?
    ) {
        self.id = id
        self.gurmukhi = gurmukhi
        self.punjabiMeaning = punjabiMeaning
        self.englishMeaning = englishMeaning
        self.ang = ang
        self.raagOrSection = raagOrSection
        self.source = source
    }

    func meaning(for displayLanguage: DisplayLanguage) -> String? {
        switch displayLanguage {
        case .gurmukhiOnly: nil
        case .gurmukhiPunjabi: punjabiMeaning
        case .gurmukhiEnglish: englishMeaning
        }
    }
}
