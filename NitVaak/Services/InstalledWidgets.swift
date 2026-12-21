import WidgetKit

/// The NitVaak widgets currently on the user's Home Screen and Lock Screen, so
/// Widget Studio can say whether they follow the Studio design.
struct InstalledWidgets: Equatable {
    var total = 0
    /// Widgets pinned to their own design in Edit Widget, which ignore Studio.
    var customized = 0
    /// Full Hukamnama widgets on the Home Screen; Lock Screen ones don't count.
    var hukamnama = 0
    var compactHukamnama = 0

    var followingStudio: Int { total - customized }
    /// Has the full Hukamnama widget but hasn't tried the compact one.
    var couldTryCompactHukamnama: Bool { hukamnama > 0 && compactHukamnama == 0 }

    /// Nil when WidgetKit can't report configurations.
    static func load() async -> InstalledWidgets? {
        // The async `currentConfigurations()` needs iOS 18; this works on iOS 17.
        let result = await withCheckedContinuation { continuation in
            WidgetCenter.shared.getCurrentConfigurations { continuation.resume(returning: $0) }
        }
        guard case .success(let infos) = result else { return nil }
        var summary = InstalledWidgets()
        for info in infos {
            guard let choice = designChoice(of: info) else { continue }
            summary.total += 1
            if info.kind == SharedConstants.hukamnamaWidgetKind, [.systemMedium, .systemLarge].contains(info.family) {
                summary.hukamnama += 1
            }
            if info.kind == SharedConstants.compactHukamnamaWidgetKind { summary.compactHukamnama += 1 }
            if choice != .studio { summary.customized += 1 }
        }
        return summary
    }

    /// An unreadable configuration counts as following Studio, its default.
    private static func designChoice(of info: WidgetInfo) -> WidgetDesignChoice? {
        switch info.kind {
        case SharedConstants.widgetKind:
            info.widgetConfigurationIntent(of: NitVaakConfigurationIntent.self)?.design ?? .studio
        case SharedConstants.hukamnamaWidgetKind, SharedConstants.compactHukamnamaWidgetKind:
            info.widgetConfigurationIntent(of: HukamnamaConfigurationIntent.self)?.design ?? .studio
        case SharedConstants.translatedVerseWidgetKind:
            info.widgetConfigurationIntent(of: ShortGurbaniConfigurationIntent.self)?.design ?? .studio
        default:
            nil
        }
    }
}
