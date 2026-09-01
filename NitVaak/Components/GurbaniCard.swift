import SwiftUI

enum GurbaniCardPresentation {
    case featured
    case compact
}

struct GurbaniCard: View {
    let verse: GurbaniVerse
    let displayLanguage: DisplayLanguage
    let fontOption: GurbaniFontOption
    let presentation: GurbaniCardPresentation
    var eyebrowIcon: String = "sun.max.fill"
    var eyebrowText: String = "TODAY’S HUKAMNAMA"

    var body: some View {
        switch presentation {
        case .featured:
            featuredCard
        case .compact:
            compactCard
        }
    }

    private var featuredCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: eyebrowIcon)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(NitVaakTheme.gold)
                    .accessibilityHidden(true)
                Text(eyebrowText)
                    .font(.caption2.weight(.bold))
                    .tracking(1.25)
                    .foregroundStyle(NitVaakTheme.moss)
                Spacer(minLength: 52)
            }
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)

            Text(verse.gurmukhi)
                .font(fontOption.font(.title2, weight: .medium))
                .foregroundStyle(NitVaakTheme.ink)
                .lineSpacing(8)
                .lineLimit(3)
                .truncationMode(.tail)
                .padding(.top, 24)

            if let translationPrompt {
                Label(translationPrompt, systemImage: "text.bubble")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(NitVaakTheme.moss)
                    .padding(.top, 20)
            }

            Divider()
                .overlay(NitVaakTheme.hairline)
                .padding(.top, 24)

            HStack(spacing: 12) {
                if let ang = verse.ang {
                    Text("ANG \(ang)")
                        .font(.caption2.weight(.bold))
                        .tracking(1)
                        .foregroundStyle(NitVaakTheme.secondaryInk)
                }

                Spacer(minLength: 8)

                Text("Read complete")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(NitVaakTheme.moss)
                Image(systemName: "arrow.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(NitVaakTheme.moss)
                    .accessibilityHidden(true)
            }
            .padding(.top, 16)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .padding(24)
        .background(featuredBackground)
    }

    private var compactCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verse.gurmukhi)
                .font(fontOption.font(.title3, weight: .medium))
                .foregroundStyle(NitVaakTheme.ink)
                .lineSpacing(6)
                .lineLimit(2)
                .truncationMode(.tail)
                .padding(.trailing, 44)

            HStack(spacing: 10) {
                if let ang = verse.ang {
                    Text("Ang \(ang)")
                }
                if verse.ang != nil, verse.raagOrSection != nil {
                    Circle()
                        .fill(NitVaakTheme.gold)
                        .frame(width: 3, height: 3)
                        .accessibilityHidden(true)
                }
                if let section = verse.raagOrSection {
                    Text(section)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .font(.caption)
            .foregroundStyle(NitVaakTheme.secondaryInk)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
    }

    private var featuredBackground: some View {
        ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(NitVaakTheme.featuredSurface)

            Circle()
                .fill(NitVaakTheme.gold.opacity(0.08))
                .frame(width: 190, height: 190)
                .offset(x: 72, y: -92)
                .accessibilityHidden(true)
        }
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(NitVaakTheme.gold.opacity(0.24), lineWidth: 0.75)
        }
        .shadow(color: NitVaakTheme.shadow, radius: 28, y: 14)
    }

    private var displayedMeaning: String? {
        verse.meaning(for: displayLanguage)
    }

    private var translationPrompt: String? {
        guard displayedMeaning != nil else { return nil }
        switch displayLanguage {
        case .gurmukhiOnly: return nil
        case .gurmukhiPunjabi: return "ਪੰਜਾਬੀ ਅਰਥ ਵੇਖੋ"
        case .gurmukhiEnglish: return "See translation"
        }
    }
}
