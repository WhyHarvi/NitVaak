import SwiftUI
import WidgetKit

struct NitVaakWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: NitVaakEntry

    private var palette: WidgetThemePalette { entry.colorTheme.palette }

    var body: some View {
        switch family {
        case .systemSmall:
            smallWidget
        case .accessoryInline:
            Text(entry.isPrepared ? "ੴ \(entry.content.gurmukhi)" : "ਨਿਤ ਵਾਕ · Open NitVaak")
        case .accessoryRectangular:
            accessoryRectangular
        default:
            mediumWidget
        }
    }

    /// Small Home Screen widget: identity mark, 2–4 lines of Gurbani at a strong,
    /// fixed size (truncated rather than shrunk), and an optional Ang — nothing else.
    private var smallWidget: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 5) {
                Text("ੴ")
                    .font(.system(.callout, design: .serif))
                    .foregroundStyle(palette.symbol)
                    .widgetAccentable()
                Text("NITVAAK")
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(1.0)
                    .foregroundStyle(palette.secondaryText)
            }

            Text(entry.content.gurmukhi)
                .font(entry.fontOption.font(.subheadline, weight: .medium))
                .foregroundStyle(palette.primaryText)
                .lineSpacing(2)
                .lineLimit(4)
                .truncationMode(.tail)

            Spacer(minLength: 0)

            if let ang = entry.content.ang {
                Text("Ang \(ang)")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(palette.secondaryText)
            }
        }
    }

    private var mediumWidget: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("ੴ")
                    .font(.system(.title2, design: .serif))
                    .foregroundStyle(palette.symbol)
                    .widgetAccentable()
                Spacer()
                Text(entry.frequency.title)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(palette.secondaryText)
            }

            HStack(alignment: .top, spacing: 8) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(palette.accent)
                    .frame(width: 3)
                    .widgetAccentable()
                Text(entry.content.gurmukhi)
                    .font(entry.fontOption.font(.title3, weight: .medium))
                    .foregroundStyle(palette.primaryText)
                    .lineSpacing(3)
                    .lineLimit(4)
                    .minimumScaleFactor(0.72)
            }

            if !entry.isPrepared {
                Text("Verified content has not been prepared yet.")
                    .font(.caption)
                    .foregroundStyle(palette.secondaryText)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)

            Text(entry.content.sourceLabel ?? "NitVaak")
                .font(.caption2)
                .foregroundStyle(palette.secondaryText)
                .lineLimit(1)
        }
    }

    private var accessoryRectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("ੴ NitVaak").font(.caption.weight(.semibold))
            Text(entry.isPrepared ? entry.content.gurmukhi : "Open NitVaak to prepare Gurbani")
                .font(entry.fontOption.font(.caption))
                .lineLimit(2)
        }
    }

}
