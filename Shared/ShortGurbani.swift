import Foundation

enum GurbaniLength: String, Codable, CaseIterable, Hashable {
    case veryShort
    case short
    case medium
}

struct WidgetSuitability: Codable, Hashable {
    let lockScreen: Bool
    let small: Bool
    let medium: Bool
    let large: Bool

    func allows(_ size: GurbaniWidgetSize) -> Bool {
        switch size {
        case .lockScreen: lockScreen
        case .small: small
        case .medium: medium
        case .large: large
        }
    }
}

/// A deliberately curated excerpt containing one or two complete source lines.
/// `sourceLineIDs` point back to the pinned Shabad OS corpus used by NitVaak.
struct ShortGurbani: Codable, Identifiable, Hashable {
    let id: String
    let gurmukhi: [String]
    let transliteration: [String]?
    let translation: String?
    let punjabiTranslation: String?
    let ang: Int?
    let raag: String?
    let author: String?
    let source: String
    let sourceLineIDs: [String]
    let sourceReference: String
    let lineCount: Int
    let tags: [String]
    let length: GurbaniLength
    let widgetSuitability: WidgetSuitability

    var gurmukhiText: String { gurmukhi.joined(separator: "\n") }

    var detailURL: URL? {
        URL(string: "nitvaak://gurbani/\(id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? id)")
    }

    var isValid: Bool {
        guard (1...2).contains(gurmukhi.count),
              lineCount == gurmukhi.count,
              sourceLineIDs.count == gurmukhi.count,
              !id.isEmpty,
              !source.isEmpty,
              !sourceReference.isEmpty,
              !tags.isEmpty,
              gurmukhi.allSatisfy({ !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }),
              gurmukhi.allSatisfy({ !$0.contains("...") && !$0.contains("…") }) else {
            return false
        }
        return transliteration.map { $0.count == gurmukhi.count } ?? true
    }
}
