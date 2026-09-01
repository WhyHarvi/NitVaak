import SwiftData
import SwiftUI
import WidgetKit

struct FavoritesView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var gurbaniService: GurbaniService
    @Query(sort: \FavoriteVerse.savedAt, order: .reverse) private var favorites: [FavoriteVerse]
    @State private var resolvedVerses: [String: GurbaniVerse] = [:]

    var body: some View {
        Group {
            if favoritePairs.isEmpty {
                ContentUnavailableView(
                    "No favorites yet",
                    systemImage: "heart",
                    description: Text("Save a verse from Home to keep it here.")
                )
            } else {
                List {
                    ForEach(favoritePairs, id: \.favorite.persistentModelID) { pair in
                        NavigationLink {
                            VerseDetailView(verse: pair.verse)
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(pair.verse.gurmukhi)
                                    .font(.system(.body, design: .serif))
                                    .lineLimit(3)
                                Text(pair.verse.source ?? "Source unavailable")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 6)
                        }
                    }
                    .onDelete(perform: removeFavorites)
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Favorites")
        .task(id: favoriteIDs) {
            let verses = await gurbaniService.verses(ids: favoriteIDs)
            resolvedVerses = Dictionary(uniqueKeysWithValues: verses.map { ($0.id, $0) })
        }
    }

    private var favoritePairs: [(favorite: FavoriteVerse, verse: GurbaniVerse)] {
        favorites.compactMap { favorite in
            guard let id = favorite.sourceID, let verse = resolvedVerses[id] else { return nil }
            return (favorite, verse)
        }
    }

    private var favoriteIDs: [String] { favorites.compactMap(\.sourceID).sorted() }

    private func removeFavorites(at offsets: IndexSet) {
        let pairs = favoritePairs
        let removedIDs = Set(offsets.compactMap { pairs[$0].favorite.sourceID })
        for index in offsets { modelContext.delete(pairs[index].favorite) }
        try? modelContext.save()
        SharedStorage.shared.favoriteSourceIDs = Set(favoriteIDs).subtracting(removedIDs)
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.widgetKind)
    }
}
