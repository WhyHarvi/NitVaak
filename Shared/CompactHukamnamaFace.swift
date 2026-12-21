import SwiftUI

/// The Compact Hukamnama layout: a title, ੴ ਸਤਿਗੁਰ ਪ੍ਰਸਾਦਿ, the opening lines of
/// the Hukamnama in slightly smaller type, and the Ang and date at the bottom.
///
/// Every part is always shown, so the "Show ੴ" and "Show Ang number" options of
/// `design` don't apply here; its color, typeface, frame and alignment do.
/// Gurbani is only ever shown as whole lines, never cut short with "…".
struct CompactHukamnamaFace: View {
    /// The extra thin space keeps the long stroke of ੴ clear of the next word.
    static let title = "ੴ \u{2009}ਹੁਕਮਨਾਮਾ ਸਾਹਿਬ"
    static let invocation = "ੴ ਸਤਿਗੁਰ ਪ੍ਰਸਾਦਿ"

    let design: WidgetDesign
    let size: WidgetFaceSize
    /// Consecutive lines from the start of the Hukamnama, in order.
    let lines: [String]
    var ang: Int? = nil
    /// The day the Hukamnama belongs to, which may be earlier than today.
    var date: Date? = nil
    /// Shown instead of Gurbani when no Hukamnama has been loaded yet.
    var message: String? = nil

    private var palette: WidgetThemePalette { design.colorTheme.palette }
    private var alignment: WidgetTextAlignment { design.alignment }
    private var isSmall: Bool { size == .small }

    var body: some View {
        WidgetFrame(style: design.frameStyle) {
            VStack(alignment: alignment.horizontal, spacing: 0) {
                heading
                Group {
                    if let message {
                        Text(message)
                            .font(.caption)
                            .foregroundStyle(palette.secondaryText)
                            .multilineTextAlignment(alignment.text)
                    } else {
                        gurbani
                    }
                }
                .padding(.vertical, isSmall ? 4 : 5)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment.frame)
                if let footer {
                    Text(footer)
                        .font(.system(size: isSmall ? 9 : 10, weight: .semibold))
                        .tracking(0.4)
                        .foregroundStyle(palette.secondaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment.frame)
        }
    }

    private var heading: some View {
        VStack(alignment: alignment.horizontal, spacing: 1) {
            Text(Self.title)
                .font(design.fontOption.font(size: isSmall ? 12 : 14, weight: .semibold))
                .foregroundStyle(palette.symbol)
                .widgetAccentable()
            if message == nil {
                Text(Self.invocation)
                    .font(design.fontOption.font(size: isSmall ? 10 : 11.5))
                    .foregroundStyle(palette.secondaryText)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }

    private var gurbani: some View {
        ViewThatFits(in: .vertical) {
            ForEach(Self.layouts(for: lines, size: size), id: \.self) { layout in
                text(layout)
            }
        }
    }

    private func text(_ layout: Layout) -> some View {
        Text(layout.text)
            .font(design.fontOption.font(size: layout.pointSize))
            .foregroundStyle(palette.primaryText)
            .lineSpacing(layout.pointSize * 0.06)
            .multilineTextAlignment(alignment.text)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: alignment.frame)
    }

    private var footer: String? {
        let parts = [ang.map { "Ang \($0)" }, date.map(Self.format)].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// The Hukamnama's own calendar day in Amritsar, whatever the phone's time zone.
    static func format(_ date: Date) -> String {
        var style = Date.FormatStyle.dateTime.day().month(.abbreviated).year()
        style.timeZone = HukamnamaDay.timeZone
        return date.formatted(style)
    }

    static func shortFormat(_ date: Date) -> String {
        var style = Date.FormatStyle.dateTime.day().month(.abbreviated)
        style.timeZone = HukamnamaDay.timeZone
        return date.formatted(style)
    }

    /// Keeps a closing ॥ (and its verse number) on the same row as the last word.
    static func keepingEndMarks(_ line: String) -> String {
        line.replacingOccurrences(of: " ॥", with: "\u{00A0}॥")
            // ॥੨੧॥੧॥ stays in one piece too; the joiner is invisible.
            .replacingOccurrences(of: "॥(?=[੦-੯])", with: "॥\u{2060}", options: .regularExpression)
    }

    struct Layout: Hashable {
        let text: String
        let pointSize: CGFloat
    }

    /// Arrangements to try, best first: as many opening lines as fit at a
    /// readable size, then the first line alone in smaller type, then — for the
    /// few Hukamnamas whose first line is too long for the widget — the shortest
    /// of the opening lines.
    static func layouts(for lines: [String], size: WidgetFaceSize) -> [Layout] {
        let readable: [CGFloat] = size == .small ? [14, 13, 12] : [15, 14, 13, 12]
        let smaller: [CGFloat] = [11, 10]
        let lines = lines.map(keepingEndMarks)
        var layouts: [Layout] = []
        for count in stride(from: lines.count, through: 1, by: -1) {
            let text = lines.prefix(count).joined(separator: "\n")
            layouts += readable.map { Layout(text: text, pointSize: $0) }
        }
        if let first = lines.first {
            layouts += smaller.map { Layout(text: first, pointSize: $0) }
        }
        if let shortest = lines.dropFirst().min(by: { $0.count < $1.count }) {
            layouts += (readable + smaller).map { Layout(text: shortest, pointSize: $0) }
        }
        return layouts
    }
}
