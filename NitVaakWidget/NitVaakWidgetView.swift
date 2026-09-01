import SwiftUI
import WidgetKit

struct NitVaakWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: NitVaakEntry

    private var palette: WidgetThemePalette { entry.colorTheme.palette }

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                framed { smallWidget }
            case .systemLarge:
                framed { largeWidget }
            case .accessoryInline:
                Text(entry.isPrepared ? "ੴ \(entry.content.gurmukhi)" : "ਨਿਤ ਵਾਕ · Open NitVaak")
            case .accessoryRectangular:
                accessoryRectangular
            default:
                framed { mediumWidget }
            }
        }
        .widgetURL(detailURL)
    }

    private func framed<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        WidgetFrame(style: entry.frameStyle, palette: palette, content: content)
    }

    private var smallWidget: some View {
        VStack(alignment: .center, spacing: 7) {
            signature
            completeLine(styles: [.body, .callout, .footnote, .caption])
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private var mediumWidget: some View {
        VStack(alignment: .center, spacing: 8) {
            signature
            completeLine(styles: [.title2, .title3, .body, .callout, .footnote])
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private var largeWidget: some View {
        VStack(alignment: .center, spacing: 12) {
            signature
            completeText(
                entry.content.largeGurmukhi ?? entry.content.gurmukhi,
                styles: [.title2, .title3, .body, .callout, .footnote, .caption]
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private var accessoryRectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("ੴ NitVaak").font(.caption.weight(.semibold))
            Text(entry.isPrepared ? entry.content.gurmukhi : "Open NitVaak to prepare Gurbani")
                .font(entry.fontOption.font(.caption))
                .lineLimit(2)
        }
    }

    private var displayedMeaning: String? {
        switch entry.displayLanguage {
        case .gurmukhiOnly: nil
        case .gurmukhiPunjabi: entry.content.punjabiMeaning
        case .gurmukhiEnglish: entry.content.englishMeaning
        }
    }

    private var signature: some View {
        Text("ੴ")
            .font(entry.fontOption.font(.caption2, weight: .semibold))
            .foregroundStyle(palette.symbol)
            .widgetAccentable()
    }

    private func completeLine(styles: [Font.TextStyle]) -> some View {
        completeText(entry.content.gurmukhi, styles: styles)
    }

    private func completeText(_ text: String, styles: [Font.TextStyle]) -> some View {
        ViewThatFits(in: .vertical) {
            if styles.contains(.title2) { fittedText(text, style: .title2) }
            if styles.contains(.title3) { fittedText(text, style: .title3) }
            if styles.contains(.body) { fittedText(text, style: .body) }
            if styles.contains(.callout) { fittedText(text, style: .callout) }
            if styles.contains(.footnote) { fittedText(text, style: .footnote) }
            fittedText(text, style: .caption)
        }
    }

    private func fittedText(_ text: String, style: Font.TextStyle) -> some View {
        Text(text)
            .font(entry.fontOption.font(style, weight: .medium))
            .foregroundStyle(palette.primaryText)
            .lineSpacing(3)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .center)
    }

    private var detailURL: URL? {
        guard entry.isPrepared else { return nil }
        return URL(string: "nitvaak://gurbani/\(entry.content.id)")
    }

}
