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
    @Published var selectedTab: AppTab = .home
    @Published var isShowingWidgetGuide = false

    func openWidgetStudio() {
        selectedTab = .widgets
    }

    func openWidgetGuide() {
        selectedTab = .widgets
        isShowingWidgetGuide = true
    }
}
