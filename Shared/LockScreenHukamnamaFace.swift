import SwiftUI

/// The Hukamnama on the Lock Screen: its title and Ang above one whole line. iOS
/// colors Lock Screen widgets itself, so only the typeface of a design applies.
struct LockScreenHukamnamaFace: View {
    let fontOption: GurbaniFontOption
    /// Lines to try in order. The first that fits is shown whole, never cut short.
    let lines: [String]
    /// The Ang, or the day of a Hukamnama that isn't today's.
    let detail: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 6) {
                Text("ੴ \u{2009}ਹੁਕਮਨਾਮਾ")
                    .font(fontOption.font(size: 12, weight: .semibold))
                    .widgetAccentable()
                Spacer(minLength: 0)
                if let detail {
                    Text(detail).font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)

            ViewThatFits(in: .vertical) {
                ForEach(Self.layouts(for: lines), id: \.self) { layout in
                    text(layout).fixedSize(horizontal: false, vertical: true)
                }
                // Only a line longer than any in the corpus's short lines gets here.
                if let last = Self.layouts(for: lines).last { text(last).minimumScaleFactor(0.6) }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private func text(_ layout: CompactHukamnamaFace.Layout) -> some View {
        Text(layout.text)
            .font(fontOption.font(size: layout.pointSize))
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    static func layouts(for lines: [String]) -> [CompactHukamnamaFace.Layout] {
        let lines = lines.map(CompactHukamnamaFace.keepingEndMarks)
        let readable: [CGFloat] = [16, 15, 14, 13, 12]
        return lines.flatMap { line in readable.map { .init(text: line, pointSize: $0) } }
            + (lines.min { $0.count < $1.count }.map { line in [11, 10, 9].map { .init(text: line, pointSize: $0) } } ?? [])
    }
}
