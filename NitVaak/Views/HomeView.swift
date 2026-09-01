import SwiftData
import SwiftUI
import WidgetKit

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var gurbaniService: GurbaniService
    @EnvironmentObject private var preferences: PreferencesService
    @Query private var favorites: [FavoriteVerse]
    @State private var now = Date()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("ੴ")
                        .font(.system(size: 44, weight: .regular, design: .serif))
                        .foregroundStyle(NitVaakTheme.moss)
                        .accessibilityLabel("Ik Onkar")
                    Text("ਨਿਤ ਵਾਕ")
                        .font(.system(.largeTitle, design: .serif, weight: .semibold))
                    Text("NitVaak")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                }

                hukamnamaStatus

                if let verse = gurbaniService.currentVerse {
                    GurbaniCard(
                        verse: verse,
                        displayLanguage: preferences.displayLanguage,
                        fontOption: preferences.fontOption,
                        isFavorite: isCurrentFavorite,
                        onFavorite: toggleFavorite
                    )

                    Label(nextChangeText, systemImage: "clock")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                } else {
                    contentUnavailable
                }
            }
            .padding(20)
        }
        .background(NitVaakTheme.sage.opacity(0.07))
        .navigationTitle("Today")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: refreshKey) {
            now = .now
            syncFavoritesToWidget()
            await gurbaniService.refresh(
                date: now,
                frequency: preferences.frequency,
                contentMode: preferences.contentMode,
                favoriteIDs: favoriteIDs
            )
        }
    }

    private var favoriteIDs: [String] {
        favorites.compactMap(\.sourceID).sorted()
    }

    private var refreshKey: String {
        "\(preferences.frequency.rawValue)|\(preferences.contentMode.rawValue)|\(favoriteIDs.joined(separator: ","))"
    }

    private var isCurrentFavorite: Bool {
        guard let id = gurbaniService.currentVerse?.id else { return false }
        return favorites.contains { $0.sourceID == id }
    }

    private var nextChangeText: String {
        let next = RotationSchedule.nextBoundary(after: now, frequency: preferences.frequency)
        return "Changes \(next.formatted(.relative(presentation: .named)))"
    }

    private func toggleFavorite() {
        guard let id = gurbaniService.currentVerse?.id else { return }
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
    }

    private func syncFavoritesToWidget() {
        SharedStorage.shared.favoriteSourceIDs = Set(favoriteIDs)
    }

    private var hukamnamaStatus: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Today’s Hukamnama")
                .font(.headline)
            Text("Not available offline yet. NitVaak will only show a daily Hukamnama after verified metadata has been installed and resolved against the local corpus.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var contentUnavailable: some View {
        switch gurbaniService.state {
        case .loading:
            ProgressView("Preparing verified Gurbani…")
                .frame(maxWidth: .infinity)
        case .ready:
            EmptyView()
        case .unavailable(let message):
            ContentUnavailableView(
                "Gurbani data unavailable",
                systemImage: "externaldrive",
                description: Text(message + " Run Scripts/setup-gurbani-database.sh, regenerate the project, and rebuild the app.")
            )
        }
    }
}
