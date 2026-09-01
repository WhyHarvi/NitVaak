import Foundation

struct GurbaniLine: Identifiable, Codable, Hashable {
    let id: String
    let gurmukhi: String
    let sourceText: String
    let ang: Int?
    let shabadID: String
    let order: Int
}

