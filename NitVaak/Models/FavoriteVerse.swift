import Foundation
import SwiftData
import WidgetKit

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

    static func isFavorite(_ id: String, in favorites: [FavoriteVerse]) -> Bool {
        favorites.contains { $0.sourceID == id }
    }

    /// Toggles favorite state for `id`, keeping SwiftData, the App Group mirror, and
    /// both widget timelines in sync. Shared by every screen that can favorite a
    /// verse (Home, Hukamnama history) so this bookkeeping lives in one place.
    static func toggle(_ id: String, in favorites: [FavoriteVerse], modelContext: ModelContext) {
        var sharedIDs = SharedStorage.shared.favoriteSourceIDs
        if let favorite = favorites.first(where: { $0.sourceID == id }) {
            modelContext.delete(favorite)
            sharedIDs.remove(id)
        } else {
            modelContext.insert(FavoriteVerse(sourceID: id))
            sharedIDs.insert(id)
        }
        try? modelContext.save()
        SharedStorage.shared.favoriteSourceIDs = sharedIDs
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.widgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.hukamnamaWidgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.compactHukamnamaWidgetKind)
    }
}
