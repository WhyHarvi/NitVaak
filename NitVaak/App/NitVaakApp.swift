import SwiftData
import SwiftUI

@main
struct NitVaakApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var gurbaniService = GurbaniService()
    @StateObject private var dailyHukamnamaService = DailyHukamnamaService()
    @StateObject private var hukamnamaHistoryService = HukamnamaHistoryService()
    @StateObject private var preferencesService = PreferencesService()
    @StateObject private var storeService = StoreService()
    @StateObject private var router = AppRouter.shared
    @StateObject private var reminder = HukamnamaReminder()
    private let hasUsedAppBefore: Bool

    init() {
        // Asked before any service writes the files this looks for.
        hasUsedAppBefore = WhatsNew.hasUsedAppBefore()
    }

    var body: some Scene {
        WindowGroup {
            RootView(hasUsedAppBefore: hasUsedAppBefore)
                .environmentObject(gurbaniService)
                .environmentObject(dailyHukamnamaService)
                .environmentObject(hukamnamaHistoryService)
                .environmentObject(preferencesService)
                .environmentObject(storeService)
                .environmentObject(router)
                .environmentObject(reminder)
        }
        .modelContainer(for: FavoriteVerse.self)
    }
}

private struct RootView: View {
    let hasUsedAppBefore: Bool

    @State private var linkedVerse: GurbaniVerse?
    @State private var isShowingLaunchPaywall = false
    @State private var whatsNew: WhatsNew.Announcement?
    @AppStorage("lastSeenWhatsNew") private var lastSeenWhatsNew = ""
    /// Set the first time the app opens, so the Premium sheet is offered exactly once.
    @AppStorage("hasSeenLaunchPaywall") private var hasSeenLaunchPaywall = false
    @EnvironmentObject private var gurbaniService: GurbaniService
    @EnvironmentObject private var store: StoreService
    @EnvironmentObject private var router: AppRouter

    var body: some View {
        TabView(selection: $router.selectedTab) {
            NavigationStack { HomeView() }
                .tabItem { Label("Home", systemImage: "house") }
                .tag(AppTab.home)

            NavigationStack { WidgetStudioView() }
                .tabItem { Label("Widgets", systemImage: "square.grid.2x2") }
                .tag(AppTab.widgets)

            NavigationStack { FavoritesView() }
                .tabItem { Label("Favorites", systemImage: "heart") }
                .tag(AppTab.favorites)

            NavigationStack { HukamnamaHistoryView() }
                .tabItem { Label("History", systemImage: "calendar") }
                .tag(AppTab.history)

            NavigationStack { SettingsView() }
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(AppTab.settings)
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
        .fullScreenCover(isPresented: $isShowingLaunchPaywall) {
            NavigationStack { PremiumView(showsContinueFree: true) }
        }
        .task(showLaunchPaywallIfNeeded)
        .task { await showWhatsNewIfNeeded() }
        .background {
            // On its own view: only one sheet can be attached to the TabView.
            Color.clear.sheet(item: $whatsNew) { announcement in
                NavigationStack {
                    WhatsNewView(
                        items: announcement.items,
                        openReminder: { openAfterDismissal { router.openReminder() } },
                        openStudio: { router.openWidgetStudio() }
                    )
                }
            }
        }
    }

    /// Waits a moment so a link that opened the app goes first; What's New then waits
    /// for the next launch.
    private func showWhatsNewIfNeeded() async {
        let items = WhatsNew.items(lastSeen: lastSeenWhatsNew, hasUsedAppBefore: hasUsedAppBefore)
        guard !items.isEmpty else {
            lastSeenWhatsNew = WhatsNew.version
            return
        }
        try? await Task.sleep(for: .seconds(0.8))
        guard !Task.isCancelled, linkedVerse == nil, router.selectedTab == .home,
              !router.isShowingWidgetGuide, !router.isShowingReminder, !isShowingLaunchPaywall else { return }
        lastSeenWhatsNew = WhatsNew.version
        whatsNew = WhatsNew.Announcement(items: items)
    }

    /// The reminder is a sheet too, so What's New has to finish closing first.
    private func openAfterDismissal(_ action: @escaping @MainActor () -> Void) {
        Task {
            try? await Task.sleep(for: .seconds(0.6))
            action()
        }
    }

    /// Offers Premium once, on the very first launch. Marked as seen before showing,
    /// so quitting the app mid-sheet doesn't bring it back.
    private func showLaunchPaywallIfNeeded() {
        guard FeatureFlags.purchasesEnabled, !hasSeenLaunchPaywall else { return }
        hasSeenLaunchPaywall = true
        guard !store.isPremium, linkedVerse == nil else { return }
        isShowingLaunchPaywall = true
    }

    private func openDeepLink(_ url: URL) {
        guard url.scheme == "nitvaak" else { return }
        whatsNew = nil
        if url.host == "hukamnama" {
            linkedVerse = nil
            router.openHukamnama()
            return
        }
        if url.host == "widgets" {
            if url.pathComponents.dropFirst().first == "guide" {
                router.openWidgetGuide()
            } else {
                router.openWidgetStudio()
            }
            return
        }
        guard url.host == "gurbani",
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
