import SwiftUI
import WidgetKit

struct NitVaakWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: NitVaakEntry

    private var palette: WidgetThemePalette { entry.colorTheme.palette }

    var body: some View {
        switch family {
        case .accessoryInline:
            Text(entry.isPrepared ? "ੴ \(entry.content.gurmukhi)" : "ਨਿਤ ਵਾਕ · Open NitVaak")
        case .accessoryRectangular:
            accessoryRectangular
        default:
            homeScreen
        }
    }

    private var homeScreen: some View {
        VStack(alignment: .leading, spacing: family == .systemSmall ? 8 : 12) {
            HStack {
                Text("ੴ")
                    .font(.system(.title2, design: .serif))
                    .foregroundStyle(palette.symbol)
                Spacer()
                Text(entry.frequency.title)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(palette.secondaryText)
            }

            HStack(alignment: .top, spacing: 8) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(palette.accent)
                    .frame(width: 3)
                Text(entry.content.gurmukhi)
                    .font(entry.fontOption.font(family == .systemSmall ? .body : .title3, weight: .medium))
                    .foregroundStyle(palette.primaryText)
                    .lineSpacing(3)
                    .lineLimit(family == .systemSmall ? 5 : 4)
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
