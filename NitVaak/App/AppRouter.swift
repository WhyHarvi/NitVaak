import SwiftUI

enum AppTab: Hashable {
    case home
    case widgets
    case favorites
    case history
    case settings
}

/// App-wide navigation, so any screen — or a `nitvaak://widgets` deep link —
/// can jump straight to Widget Studio or the widget guide.
@MainActor
final class AppRouter: ObservableObject {
    /// Shared so a notification tap, which arrives outside SwiftUI, can navigate.
    static let shared = AppRouter()

    @Published var selectedTab: AppTab = .home
    @Published var isShowingWidgetGuide = false
    @Published var isShowingReminder = false

    func openWidgetStudio() {
        selectedTab = .widgets
    }

    /// Home opens on the daily Hukamnama.
    func openHukamnama() {
        isShowingWidgetGuide = false
        isShowingReminder = false
        selectedTab = .home
    }

    func openReminder() {
        selectedTab = .home
        isShowingReminder = true
    }

    func openWidgetGuide() {
        selectedTab = .widgets
        isShowingWidgetGuide = true
    }
}
