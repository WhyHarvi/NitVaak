import Foundation
import SwiftData

@Model
final class FavoriteVerse {
    @Attribute(.unique) var verseID: Int
    var sourceID: String?
    var savedAt: Date

    init(sourceID: String, savedAt: Date = .now) {
        self.verseID = sourceID.unicodeScalars.reduce(17) { ($0 &* 31) &+ Int($1.value) }
        self.sourceID = sourceID
        self.savedAt = savedAt
    }
}
