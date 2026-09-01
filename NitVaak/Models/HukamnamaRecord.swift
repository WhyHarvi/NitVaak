import Foundation

enum HukamnamaSource: String, Codable, Hashable {
    case sgpc
    case bundled
    case remote
    case development
}

struct HukamnamaRecord: Codable, Identifiable, Hashable {
    let id: String
    let date: Date
    let ang: Int?
    let startingLineID: String?
    let shabadID: String?
    let endingLineID: String?
    let source: HukamnamaSource
    let sourceURL: URL?
    let fetchedAt: Date?
    let datasetVersion: String?
    let punjabiExplanation: String?
    let englishTranslation: String?

    init(
        id: String,
        date: Date,
        ang: Int?,
        startingLineID: String?,
        shabadID: String?,
        endingLineID: String?,
        source: HukamnamaSource,
        sourceURL: URL? = nil,
        fetchedAt: Date? = nil,
        datasetVersion: String? = nil,
        punjabiExplanation: String? = nil,
        englishTranslation: String? = nil
    ) {
        self.id = id
        self.date = date
        self.ang = ang
        self.startingLineID = startingLineID
        self.shabadID = shabadID
        self.endingLineID = endingLineID
        self.source = source
        self.sourceURL = sourceURL
        self.fetchedAt = fetchedAt
        self.datasetVersion = datasetVersion
        self.punjabiExplanation = punjabiExplanation
        self.englishTranslation = englishTranslation
    }
}

struct ResolvedHukamnama: Hashable {
    let record: HukamnamaRecord
    let shabad: GurbaniShabad
}
