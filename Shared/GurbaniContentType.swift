import Foundation

enum GurbaniContentType: String, Codable, Hashable {
    case shortGurbani
    case vaak
    case hukamnama
}

enum GurbaniWidgetSize: String, Codable, Hashable {
    case lockScreen
    case small
    case medium
    case large
}

/// Presentation-neutral content metadata. Long-form content must be explicitly
/// approved as an excerpt before it can be considered for a widget.
struct GurbaniContent: Identifiable, Hashable {
    let id: String
    let type: GurbaniContentType
    let shortGurbani: ShortGurbani?
    let widgetSuitability: WidgetSuitability
    let isApprovedWidgetExcerpt: Bool

    static func short(_ entry: ShortGurbani) -> GurbaniContent {
        GurbaniContent(
            id: entry.id,
            type: .shortGurbani,
            shortGurbani: entry,
            widgetSuitability: entry.widgetSuitability,
            isApprovedWidgetExcerpt: true
        )
    }
}

func isSuitable(_ content: GurbaniContent, for size: GurbaniWidgetSize) -> Bool {
    guard content.widgetSuitability.allows(size) else { return false }

    switch (content.type, size) {
    case (.shortGurbani, _):
        return content.shortGurbani?.isValid == true
    case (.vaak, .medium), (.vaak, .large):
        return content.isApprovedWidgetExcerpt
    case (.hukamnama, .large):
        return content.isApprovedWidgetExcerpt
    case (.vaak, _), (.hukamnama, _):
        return false
    }
}

