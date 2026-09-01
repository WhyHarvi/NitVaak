import Foundation

struct GurbaniShabad: Identifiable, Codable, Hashable {
    let id: String
    let lines: [GurbaniLine]
    let ang: Int?
    let section: String?
    let writer: String?
    let source: String
}

