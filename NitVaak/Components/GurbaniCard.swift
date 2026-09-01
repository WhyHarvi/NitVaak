import SwiftUI

struct GurbaniCard: View {
    let verse: GurbaniVerse
    let displayLanguage: DisplayLanguage
    let fontOption: GurbaniFontOption
    let isFavorite: Bool
    let onFavorite: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(alignment: .top, spacing: 16) {
                Capsule()
                    .fill(NitVaakTheme.gold.opacity(0.55))
                    .frame(width: 3)
                    .padding(.vertical, 2)

                Text(verse.gurmukhi)
                    .font(fontOption.font(.title, weight: .medium))
                    .lineSpacing(9)
                    .lineLimit(6)
                    .truncationMode(.tail)
                    .accessibilityLabel("Gurmukhi text: \(verse.gurmukhi)")

                Spacer(minLength: 0)

                favoriteButton
            }

            if let meaning = displayedMeaning {
                Text(meaning)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(alignment: .center) {
                if let metadataLine {
                    metadataLine
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(26)
        .background(NitVaakTheme.cardSurface, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 24, y: 10)
    }

    private var favoriteButton: some View {
        Button(action: onFavorite) {
            Image(systemName: isFavorite ? "heart.fill" : "heart")
                .font(.system(size: 17))
                .frame(width: 36, height: 36)
                .background(
                    Circle().fill(isFavorite ? NitVaakTheme.clay.opacity(0.14) : Color.clear)
                )
        }
        .buttonStyle(.plain)
        .foregroundStyle(isFavorite ? NitVaakTheme.clay : .secondary)
        .accessibilityLabel(isFavorite ? "Remove from favorites" : "Add to favorites")
    }

    private var displayedMeaning: String? {
        switch displayLanguage {
        case .gurmukhiOnly: nil
        case .gurmukhiPunjabi: verse.punjabiMeaning
        case .gurmukhiEnglish: verse.englishMeaning
        }
    }

    private var metadataLine: Text? {
        var segments: [Text] = []
        if let ang = verse.ang {
            segments.append(Text("Ang \(ang)").fontWeight(.medium))
        }
        if let raag = verse.raagOrSection {
            segments.append(Text(raag))
        }
        if let source = verse.source {
            segments.append(Text(source))
        }
        guard let first = segments.first else { return nil }
        let dot = Text("   ·   ").foregroundStyle(.tertiary)
        return segments.dropFirst().reduce(first) { $0 + dot + $1 }
    }
}
