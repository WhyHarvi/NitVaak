import SwiftData
import SwiftUI
import WidgetKit

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var gurbaniService: GurbaniService
    @EnvironmentObject private var dailyHukamnamaService: DailyHukamnamaService
    @EnvironmentObject private var preferences: PreferencesService
    @Query private var favorites: [FavoriteVerse]
    @State private var now = Date()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 36) {
                header
                hukamnamaSection

                if let verse = gurbaniService.currentVerse {
                    VStack(alignment: .leading, spacing: 12) {
                        sectionLabel("Current NitVaak", systemImage: "clock.arrow.circlepath")
                        NavigationLink {
                            VerseDetailView(verse: verse, title: "Gurbani")
                        } label: {
                            GurbaniCard(
                                verse: verse,
                                displayLanguage: preferences.displayLanguage,
                                fontOption: preferences.fontOption,
                                isFavorite: isCurrentFavorite,
                                onFavorite: toggleFavorite
                            )
                        }
                        .buttonStyle(.plain)

                        nextChangeLabel
                    }
                } else {
                    contentUnavailable
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 32)
        }
        .background(NitVaakTheme.canvas)
        .navigationTitle("Today")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: refreshKey) {
            now = .now
            syncFavoritesToWidget()
            async let gurbani: Void = gurbaniService.refresh(
                date: now,
                frequency: preferences.frequency,
                contentMode: preferences.contentMode,
                favoriteIDs: favoriteIDs
            )
            async let hukamnama: Void = dailyHukamnamaService.refresh(date: now)
            _ = await (gurbani, hukamnama)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("ੴ")
                .font(.system(size: 42, weight: .regular, design: .serif))
                .foregroundStyle(NitVaakTheme.moss)
                .accessibilityLabel("Ik Onkar")
            Text("ਨਿਤ ਵਾਕ")
                .font(.system(.largeTitle, design: .serif, weight: .semibold))
            Text("NITVAAK")
                .font(.caption.weight(.semibold))
                .tracking(1.6)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var hukamnamaSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionLabel("Today's Hukamnama Sahib", systemImage: "sun.horizon")

            if let resolved = dailyHukamnamaService.current {
                NavigationLink {
                    VerseDetailView(verse: hukamnamaVerse(resolved), title: "Hukamnama Sahib")
                } label: {
                    GurbaniCard(
                        verse: hukamnamaVerse(resolved),
                        displayLanguage: preferences.displayLanguage,
                        fontOption: preferences.fontOption,
                        isFavorite: isFavorite(resolved.shabad.id),
                        onFavorite: { toggleFavorite(resolved.shabad.id) }
                    )
                }
                .buttonStyle(.plain)
                hukamnamaSource(resolved)
            } else {
                switch dailyHukamnamaService.state {
                case .loading:
                    ProgressView("Checking today’s verified Hukamnama…")
                        .tint(NitVaakTheme.moss)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                case .available:
                    EmptyView()
                case .unavailable(let message):
                    hukamnamaUnavailable(message)
                }
            }
        }
    }

    private func hukamnamaVerse(_ resolved: ResolvedHukamnama) -> GurbaniVerse {
        GurbaniVerse(
            shabad: resolved.shabad,
            punjabiMeaning: resolved.record.punjabiExplanation,
            englishMeaning: resolved.record.englishTranslation
        )
    }

    @ViewBuilder
    private func hukamnamaSource(_ resolved: ResolvedHukamnama) -> some View {
        if let sourceURL = resolved.record.sourceURL {
            Link(destination: sourceURL) {
                Label("Verified from SGPC · View source", systemImage: "checkmark.seal.fill")
                    .font(.caption)
                    .foregroundStyle(NitVaakTheme.moss)
            }
        } else {
            Label("Verified against the bundled Shabad OS corpus", systemImage: "checkmark.seal.fill")
                .font(.caption)
                .foregroundStyle(NitVaakTheme.moss)
        }
    }

    private func hukamnamaUnavailable(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "sun.horizon")
                .font(.title3)
                .foregroundStyle(NitVaakTheme.gold)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 3) {
                Text("Today’s Hukamnama is not available yet")
                    .font(.subheadline.weight(.medium))
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .background(NitVaakTheme.cardSurface.opacity(0.6), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func sectionLabel(_ text: String, systemImage: String) -> some View {
        Label {
            Text(text)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
        } icon: {
            Image(systemName: systemImage)
                .foregroundStyle(NitVaakTheme.moss)
        }
    }

    private var nextChangeLabel: some View {
        Label(nextChangeText, systemImage: "clock")
            .font(.caption)
            .foregroundStyle(.tertiary)
            .frame(maxWidth: .infinity, alignment: .center)
    }

    private var favoriteIDs: [String] {
        favorites.compactMap(\.sourceID).sorted()
    }

    private var refreshKey: String {
        "\(preferences.frequency.rawValue)|\(preferences.contentMode.rawValue)|\(favoriteIDs.joined(separator: ","))"
    }

    private var isCurrentFavorite: Bool {
        guard let id = gurbaniService.currentVerse?.id else { return false }
        return favorites.contains { $0.sourceID == id }
    }

    private var nextChangeText: String {
        let next = RotationSchedule.nextBoundary(after: now, frequency: preferences.frequency)
        return "Changes \(next.formatted(.relative(presentation: .named)))"
    }

    private func toggleFavorite() {
        guard let id = gurbaniService.currentVerse?.id else { return }
        toggleFavorite(id)
    }

    private func isFavorite(_ id: String) -> Bool {
        favorites.contains { $0.sourceID == id }
    }

    private func toggleFavorite(_ id: String) {
        var sharedIDs = SharedStorage.shared.favoriteSourceIDs
        if let favorite = favorites.first(where: { $0.sourceID == id }) {
            modelContext.delete(favorite)
            sharedIDs.remove(id)
        } else {
            modelContext.insert(FavoriteVerse(sourceID: id))
            sharedIDs.insert(id)
        }
        try? modelContext.save()
        SharedStorage.shared.favoriteSourceIDs = sharedIDs
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.widgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.hukamnamaWidgetKind)
    }

    private func syncFavoritesToWidget() {
        SharedStorage.shared.favoriteSourceIDs = Set(favoriteIDs)
    }

    @ViewBuilder
    private var contentUnavailable: some View {
        switch gurbaniService.state {
        case .loading:
            ProgressView("Preparing verified Gurbani…")
                .tint(NitVaakTheme.moss)
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
        case .ready:
            EmptyView()
        case .unavailable(let message):
            ContentUnavailableView(
                "Gurbani data unavailable",
                systemImage: "externaldrive",
                description: Text(message + " Run Scripts/setup-gurbani-database.sh, regenerate the project, and rebuild the app.")
            )
        }
    }
}
