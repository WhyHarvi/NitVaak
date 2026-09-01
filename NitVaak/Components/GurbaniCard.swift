import SwiftUI

struct GurbaniCard: View {
    let verse: GurbaniVerse
    let displayLanguage: DisplayLanguage
    let fontOption: GurbaniFontOption
    let isFavorite: Bool
    let onFavorite: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .top, spacing: 14) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(NitVaakTheme.clay)
                    .frame(width: 4)

                Text(verse.gurmukhi)
                    .font(fontOption.font(.title2, weight: .medium))
                    .lineSpacing(7)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel("Gurmukhi text: \(verse.gurmukhi)")
            }

            if let meaning = displayedMeaning {
                Text(meaning)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            HStack {
                Text(metadata)
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Spacer()

                Button(action: onFavorite) {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .foregroundStyle(isFavorite ? NitVaakTheme.clay : .secondary)
                .accessibilityLabel(isFavorite ? "Remove from favorites" : "Add to favorites")
            }
        }
        .padding(24)
        .background(NitVaakTheme.sand.opacity(0.42), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(NitVaakTheme.sage.opacity(0.25), lineWidth: 1)
        }
    }

    private var displayedMeaning: String? {
        switch displayLanguage {
        case .gurmukhiOnly: nil
        case .gurmukhiPunjabi: verse.punjabiMeaning
        case .gurmukhiEnglish: verse.englishMeaning
        }
    }

    private var metadata: String {
        [verse.ang.map { "Ang \($0)" }, verse.source]
            .compactMap { $0 }
            .joined(separator: " · ")
    }
}

