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
}

struct ResolvedHukamnama: Hashable {
    let record: HukamnamaRecord
    let shabad: GurbaniShabad
}

