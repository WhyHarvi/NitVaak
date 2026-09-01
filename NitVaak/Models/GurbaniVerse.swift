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
        self.punjabiMeaning = punjabiMeaning
        self.englishMeaning = englishMeaning
        ang = shabad.ang
        raagOrSection = shabad.section
        source = [shabad.source, shabad.writer].compactMap { $0 }.joined(separator: " · ")
    }

    func meaning(for displayLanguage: DisplayLanguage) -> String? {
        switch displayLanguage {
        case .gurmukhiOnly: nil
        case .gurmukhiPunjabi: punjabiMeaning
        case .gurmukhiEnglish: englishMeaning
        }
    }
}
