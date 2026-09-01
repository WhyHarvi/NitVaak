import SwiftUI
import WidgetKit

enum WidgetPalette {
    static let background = Color(red: 0.91, green: 0.86, blue: 0.78)
    static let moss = Color(red: 0.31, green: 0.38, blue: 0.24)
    static let clay = Color(red: 0.69, green: 0.55, blue: 0.43)
}

struct NitVaakWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: NitVaakEntry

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
                    .foregroundStyle(WidgetPalette.moss)
                Spacer()
                Text(entry.frequency.title)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .top, spacing: 8) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(WidgetPalette.clay)
                    .frame(width: 3)
                Text(entry.content.gurmukhi)
                    .font(.system(family == .systemSmall ? .body : .title3, design: .serif, weight: .medium))
                    .lineSpacing(3)
                    .lineLimit(family == .systemSmall ? 5 : 4)
                    .minimumScaleFactor(0.72)
            }

            if !entry.isPrepared {
                Text("Verified content has not been prepared yet.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)

            Text(entry.content.sourceLabel ?? "NitVaak")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private var accessoryRectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("ੴ NitVaak").font(.caption.weight(.semibold))
            Text(entry.isPrepared ? entry.content.gurmukhi : "Open NitVaak to prepare Gurbani")
                .font(.system(.caption, design: .serif))
                .lineLimit(2)
        }
    }

}
