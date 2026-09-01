import Foundation

struct GurbaniLine: Identifiable, Codable, Hashable {
    let id: String
    let gurmukhi: String
    let sourceText: String
    let ang: Int?
    let shabadID: String
    let order: Int
    let punjabiTranslation: String?
    let englishTranslation: String?

    init(
        id: String,
        gurmukhi: String,
        sourceText: String,
        ang: Int?,
        shabadID: String,
        order: Int,
        punjabiTranslation: String? = nil,
        englishTranslation: String? = nil
    ) {
        self.id = id
        self.gurmukhi = gurmukhi
        self.sourceText = sourceText
        self.ang = ang
        self.shabadID = shabadID
        self.order = order
        self.punjabiTranslation = punjabiTranslation
        self.englishTranslation = englishTranslation
    }
}
