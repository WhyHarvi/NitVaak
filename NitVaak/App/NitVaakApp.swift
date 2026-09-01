import SwiftData
import SwiftUI

@main
struct NitVaakApp: App {
    @StateObject private var gurbaniService = GurbaniService()
    @StateObject private var dailyHukamnamaService = DailyHukamnamaService()
    @StateObject private var hukamnamaHistoryService = HukamnamaHistoryService()
    @StateObject private var preferencesService = PreferencesService()
    @StateObject private var storeService = StoreService()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(gurbaniService)
                .environmentObject(dailyHukamnamaService)
                .environmentObject(hukamnamaHistoryService)
                .environmentObject(preferencesService)
                .environmentObject(storeService)
        }
        .modelContainer(for: FavoriteVerse.self)
    }
}

private struct RootView: View {
    @State private var linkedVerse: GurbaniVerse?
    @EnvironmentObject private var gurbaniService: GurbaniService

    var body: some View {
        TabView {
            NavigationStack { HomeView() }
                .tabItem { Label("Home", systemImage: "house") }

            NavigationStack { FavoritesView() }
                .tabItem { Label("Favorites", systemImage: "heart") }

            NavigationStack { HukamnamaHistoryView() }
                .tabItem { Label("History", systemImage: "calendar") }

            NavigationStack { SettingsView() }
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .tint(NitVaakTheme.moss)
        .onOpenURL(perform: openDeepLink)
        .sheet(item: $linkedVerse) { verse in
            NavigationStack {
                VerseDetailView(verse: verse, title: "Short Gurbani")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { linkedVerse = nil }
                        }
                    }
            }
        }
    }

    private func openDeepLink(_ url: URL) {
        guard url.scheme == "nitvaak", url.host == "gurbani",
              let id = url.pathComponents.dropFirst().first else { return }
        if let entry = ShortGurbaniRepository().entry(for: id) {
            linkedVerse = GurbaniVerse(
                id: entry.id,
                gurmukhi: entry.gurmukhiText,
                punjabiMeaning: entry.punjabiTranslation,
                englishMeaning: entry.translation,
                ang: entry.ang,
                raagOrSection: entry.raag,
                source: [entry.source, entry.author].compactMap { $0 }.joined(separator: " · ")
            )
        } else {
            Task { linkedVerse = await gurbaniService.verses(ids: [id]).first }
        }
    }
}
