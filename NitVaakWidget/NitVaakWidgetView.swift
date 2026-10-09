import SwiftUI
import WidgetKit

struct NitVaakWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: NitVaakEntry

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                face(.small, text: entry.content.gurmukhi)
            case .systemLarge:
                face(.large, text: entry.content.largeGurmukhi ?? entry.content.gurmukhi)
            case .accessoryInline:
                Text(entry.isPrepared ? "ੴ \(entry.content.gurmukhi)" : "ਨਿਤ ਵਾਕ · Open NitVaak")
            case .accessoryRectangular:
                accessoryRectangular
            default:
                face(.medium, text: entry.content.gurmukhi)
            }
        }
        .widgetURL(detailURL)
    }

    private func face(_ size: WidgetFaceSize, text: String) -> some View {
        WidgetVerseFace(
            design: entry.design,
            size: size,
            gurmukhi: text,
            meaning: meaning(for: size),
            reference: entry.isPrepared ? entry.content.ang.map { "Ang \($0)" } : nil
        )
    }

    /// The translation matching the text shown: the large widget's longer
    /// excerpt has its own meaning fields in the cached payload.
    private func meaning(for size: WidgetFaceSize) -> String? {
        guard entry.isPrepared else { return nil }
        let content = entry.content
        let usesLargeText = size == .large && content.largeGurmukhi != nil
        switch entry.displayLanguage {
        case .gurmukhiOnly: return nil
        case .gurmukhiPunjabi: return usesLargeText ? content.largePunjabiMeaning : content.punjabiMeaning
        case .gurmukhiEnglish: return usesLargeText ? content.largeEnglishMeaning : content.englishMeaning
        }
    }

    private var accessoryRectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("ੴ NitVaak").font(.caption.weight(.semibold))
            Text(entry.isPrepared ? entry.content.gurmukhi : "Open NitVaak to prepare Gurbani")
                .font(entry.design.fontOption.font(.caption))
                .lineLimit(2)
        }
    }

    private var detailURL: URL? {
        guard entry.isPrepared else { return nil }
        return URL(string: "nitvaak://gurbani/\(entry.content.id)")
    }
}
