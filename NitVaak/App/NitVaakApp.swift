import SwiftData
import SwiftUI

@main
struct NitVaakApp: App {
    @StateObject private var gurbaniService = GurbaniService()
    @StateObject private var dailyHukamnamaService = DailyHukamnamaService()
    @StateObject private var preferencesService = PreferencesService()
    @StateObject private var storeService = StoreService()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(gurbaniService)
                .environmentObject(dailyHukamnamaService)
                .environmentObject(preferencesService)
                .environmentObject(storeService)
        }
        .modelContainer(for: FavoriteVerse.self)
    }
}

private struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack { HomeView() }
                .tabItem { Label("Home", systemImage: "house") }

            NavigationStack { FavoritesView() }
                .tabItem { Label("Favorites", systemImage: "heart") }

            NavigationStack { SettingsView() }
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .tint(NitVaakTheme.moss)
    }
}
