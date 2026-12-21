import SwiftData
import SwiftUI

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var gurbaniService: GurbaniService
    @EnvironmentObject private var dailyHukamnamaService: DailyHukamnamaService
    @EnvironmentObject private var preferences: PreferencesService
    @EnvironmentObject private var store: StoreService
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var reminder: HukamnamaReminder
    @Environment(\.scenePhase) private var scenePhase
    @Query private var favorites: [FavoriteVerse]
    @State private var now = Date()
    @State private var installedWidgets: InstalledWidgets?
    @State private var sharing: ResolvedHukamnama?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                homeHeader
                hukamnamaSection
                moreGurbaniSection
                if installedWidgets?.total == 0 {
                    widgetPromo
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 36)
        }
        .background(NitVaakTheme.canvas.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .task(id: refreshKey) {
            await keepHomeContentInSync()
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            installedWidgets = await InstalledWidgets.load()
        }
        .sheet(item: $sharing) { hukamnama in
            NavigationStack { HukamnamaShareView(hukamnama: hukamnama) }
        }
        .sheet(isPresented: $router.isShowingReminder) {
            NavigationStack { ReminderView(showsDoneButton: true) }
        }
    }

    /// Shown only while no NitVaak widget is installed.
    private var widgetPromo: some View {
        HStack(alignment: .center, spacing: 16) {
            WidgetDesignSwatch(design: preferences.design.available(isPremium: store.isPremium), side: 58)
            VStack(alignment: .leading, spacing: 4) {
                Text("Keep Gurbani on your Home Screen")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(NitVaakTheme.ink)
                Text("Add a NitVaak widget in about 20 seconds.")
                    .font(.caption)
                    .foregroundStyle(NitVaakTheme.secondaryInk)
                Button {
                    router.openWidgetGuide()
                } label: {
                    Label("Show me how", systemImage: "arrow.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(NitVaakTheme.moss)
                        .frame(minHeight: 32)
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
        }
        .padding(18)
        .background(NitVaakTheme.cardSurface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(NitVaakTheme.hairline, lineWidth: 0.75)
        }
    }

    private var homeHeader: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                Text(now.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                    .font(.caption.weight(.semibold))
                    .textCase(.uppercase)
                    .tracking(1.15)
                    .foregroundStyle(NitVaakTheme.secondaryInk)

                Text("ਨਿਤ ਵਾਕ")
                    .font(.system(.largeTitle, design: .serif, weight: .semibold))
                    .foregroundStyle(NitVaakTheme.ink)

                Text("A quiet word for today")
                    .font(.subheadline)
                    .foregroundStyle(NitVaakTheme.secondaryInk)
            }

            Spacer(minLength: 12)

            Text("ੴ")
                .font(.system(size: 34, weight: .regular, design: .serif))
                .foregroundStyle(NitVaakTheme.moss)
                .frame(width: 62, height: 62)
                .background(NitVaakTheme.cardSurface, in: Circle())
                .overlay(Circle().stroke(NitVaakTheme.gold.opacity(0.30), lineWidth: 0.75))
                .shadow(color: NitVaakTheme.shadow, radius: 14, y: 7)
                .accessibilityLabel("Ik Onkar")
        }
        .accessibilityElement(children: .contain)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    @ViewBuilder
    private var hukamnamaSection: some View {
        if let resolved = dailyHukamnamaService.current {
            let verse = hukamnamaVerse(resolved)
            let isToday = HukamnamaDay.key(for: resolved.record.date) == HukamnamaDay.key(for: now)
            VStack(alignment: .leading, spacing: 14) {
                sectionHeading(
                    isToday ? "Today’s Hukamnama" : "Most Recent Hukamnama",
                    detail: "Sri Harmandir Sahib"
                )

                if !isToday {
                    Text("Today’s hasn’t published yet — usually around Amrit Vela. Showing the last verified one.")
                        .font(.caption)
                        .foregroundStyle(NitVaakTheme.secondaryInk)
                }

                ZStack(alignment: .topTrailing) {
                    NavigationLink {
                        VerseDetailView(verse: verse, title: "Hukamnama Sahib", hukamnama: resolved)
                    } label: {
                        GurbaniCard(
                            verse: verse,
                            displayLanguage: preferences.displayLanguage,
                            fontOption: preferences.fontOption,
                            presentation: .featured
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Open today’s Hukamnama Sahib\(verse.ang.map { ", Ang \($0)" } ?? "")")
                    .accessibilityHint("Shows the complete Gurbani and selected translation")

                    favoriteButton(for: resolved.shabad.id)
                        .padding(18)
                }

                HStack(spacing: 10) {
                    verifiedSource(resolved.record.sourceURL)
                    Spacer(minLength: 0)
                    HukamnamaActionButton(title: "Daily reminder", systemImage: reminder.isOn ? "bell.fill" : "bell") {
                        router.isShowingReminder = true
                    }
                    HukamnamaActionButton(title: "Share Hukamnama", systemImage: "square.and.arrow.up") {
                        sharing = resolved
                    }
                }
            }
        } else {
            hukamnamaState
        }
    }

    @ViewBuilder
    private var moreGurbaniSection: some View {
        let shortVerse = todaysTranslatedVerse
        VStack(alignment: .leading, spacing: 14) {
            sectionHeading("More Gurbani", detail: nextChangeText)

            VStack(spacing: 0) {
                if let verse = gurbaniService.currentVerse {
                    readingRow(
                        verse: verse,
                        title: "For this moment",
                        detailTitle: "Gurbani",
                        displayLanguage: preferences.displayLanguage
                    )
                } else {
                    contentUnavailable
                        .padding(18)
                }

                if gurbaniService.currentVerse != nil, shortVerse != nil {
                    Divider().overlay(NitVaakTheme.hairline).padding(.leading, 20)
                }

                if let verse = shortVerse {
                    readingRow(
                        verse: verse,
                        title: "Short verse",
                        detailTitle: "Short Gurbani",
                        displayLanguage: preferences.displayLanguage
                    )
                }
            }
            .background(NitVaakTheme.cardSurface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(NitVaakTheme.hairline, lineWidth: 0.75)
            }
        }
    }

    private func readingRow(
        verse: GurbaniVerse,
        title: String,
        detailTitle: String,
        displayLanguage: DisplayLanguage
    ) -> some View {
        ZStack(alignment: .topTrailing) {
            NavigationLink {
                VerseDetailView(verse: verse, title: detailTitle)
            } label: {
                VStack(alignment: .leading, spacing: 12) {
                    Text(title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(NitVaakTheme.moss)
                    GurbaniCard(
                        verse: verse,
                        displayLanguage: displayLanguage,
                        fontOption: preferences.fontOption,
                        presentation: .compact
                    )
                }
                .padding(20)
            }
            .buttonStyle(.plain)

            favoriteButton(for: verse.id)
                .padding(10)
        }
        .accessibilityElement(children: .contain)
    }

    private func sectionHeading(_ title: String, detail: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(NitVaakTheme.ink)
            Spacer(minLength: 8)
            Text(detail)
                .font(.caption)
                .foregroundStyle(NitVaakTheme.secondaryInk)
                .lineLimit(1)
        }
    }

    @ViewBuilder
    private func verifiedSource(_ sourceURL: URL?) -> some View {
        if let sourceURL {
            Link(destination: sourceURL) {
                Label("Verified by SGPC", systemImage: "checkmark.seal.fill")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(NitVaakTheme.moss)
                    .frame(minHeight: 32)
            }
            .accessibilityHint("Opens the official SGPC webpage")
        }
    }

    @ViewBuilder
    private var currentNitVaakSection: some View {
        if let verse = gurbaniService.currentVerse {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text("For this moment")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(NitVaakTheme.ink)
                    Spacer(minLength: 12)
                    Text(nextChangeText)
                        .font(.caption)
                        .foregroundStyle(NitVaakTheme.secondaryInk)
                }
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)

                ZStack(alignment: .topTrailing) {
                    NavigationLink {
                        VerseDetailView(verse: verse, title: "Gurbani")
                    } label: {
                        GurbaniCard(
                            verse: verse,
                            displayLanguage: .gurmukhiOnly,
                            fontOption: preferences.fontOption,
                            presentation: .compact
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Open current NitVaak\(verse.ang.map { ", Ang \($0)" } ?? "")")
                    .accessibilityHint("Shows the complete Gurbani")

                    favoriteButton(for: verse.id)
                        .padding(10)
                }
            }
        } else {
            contentUnavailable
        }
    }

    @ViewBuilder
    private var translatedVerseSection: some View {
        if let verse = todaysTranslatedVerse {
            VStack(alignment: .leading, spacing: 12) {
                Text("A Short Verse")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(NitVaakTheme.ink)

                ZStack(alignment: .topTrailing) {
                    NavigationLink {
                        VerseDetailView(verse: verse, title: "Gurbani")
                    } label: {
                        GurbaniCard(
                            verse: verse,
                            displayLanguage: preferences.displayLanguage,
                            fontOption: preferences.fontOption,
                            presentation: .featured,
                            eyebrowIcon: "text.quote",
                            eyebrowText: "SHORT GURBANI VERSE"
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Open short Gurbani verse\(verse.ang.map { ", Ang \($0)" } ?? "")")
                    .accessibilityHint("Shows the complete verse and selected translation")

                    favoriteButton(for: verse.id)
                        .padding(18)
                }
            }
        }
    }

    private var todaysTranslatedVerse: GurbaniVerse? {
        gurbaniService.shortVerse(for: now, frequency: preferences.frequency)
    }

    @ViewBuilder
    private var hukamnamaState: some View {
        switch dailyHukamnamaService.state {
        case .loading:
            stateCard {
                ProgressView()
                    .tint(NitVaakTheme.moss)
                Text("Preparing today’s Hukamnama…")
                    .font(.subheadline)
                    .foregroundStyle(NitVaakTheme.secondaryInk)
            }
        case .available:
            EmptyView()
        case .unavailable(let message):
            stateCard {
                Image(systemName: "sun.horizon")
                    .foregroundStyle(NitVaakTheme.gold)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Hukamnama not available yet")
                        .font(.subheadline.weight(.semibold))
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(NitVaakTheme.secondaryInk)
                        .lineLimit(2)
                }
            }
        }
    }

    private func stateCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 14, content: content)
            .frame(maxWidth: .infinity, minHeight: 126, alignment: .center)
            .padding(20)
            .background(NitVaakTheme.cardSurface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(NitVaakTheme.hairline, lineWidth: 0.75)
            }
    }

    private func favoriteButton(for id: String) -> some View {
        Button {
            toggleFavorite(id)
        } label: {
            Image(systemName: isFavorite(id) ? "heart.fill" : "heart")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(isFavorite(id) ? NitVaakTheme.clay : NitVaakTheme.secondaryInk)
                .frame(width: 44, height: 44)
                .background(NitVaakTheme.cardSurface.opacity(0.94), in: Circle())
                .overlay(Circle().stroke(NitVaakTheme.hairline, lineWidth: 0.75))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isFavorite(id) ? "Remove from favorites" : "Add to favorites")
    }

    private func hukamnamaVerse(_ resolved: ResolvedHukamnama) -> GurbaniVerse {
        GurbaniVerse(
            shabad: resolved.shabad,
            punjabiMeaning: resolved.record.punjabiExplanation,
            englishMeaning: resolved.record.englishTranslation
        )
    }

    private var favoriteIDs: [String] {
        favorites.compactMap(\.sourceID).sorted()
    }

    private var refreshKey: String {
        "\(preferences.frequency.rawValue)|\(preferences.contentMode.rawValue)|\(favoriteIDs.joined(separator: ","))"
    }

    private var nextChangeText: String {
        let next = RotationSchedule.nextBoundary(after: now, frequency: preferences.frequency)
        return "Changes \(next.formatted(.relative(presentation: .named)))"
    }

    private func isFavorite(_ id: String) -> Bool {
        FavoriteVerse.isFavorite(id, in: favorites)
    }

    private func toggleFavorite(_ id: String) {
        FavoriteVerse.toggle(id, in: favorites, modelContext: modelContext)
    }

    private func syncFavoritesToWidget() {
        SharedStorage.shared.favoriteSourceIDs = Set(favoriteIDs)
    }

    private func keepHomeContentInSync() async {
        while !Task.isCancelled {
            let refreshDate = Date()
            now = refreshDate
            syncFavoritesToWidget()

            async let gurbani: Void = gurbaniService.refresh(
                date: refreshDate,
                frequency: preferences.frequency,
                contentMode: preferences.contentMode,
                favoriteIDs: favoriteIDs
            )
            async let hukamnama: Void = dailyHukamnamaService.refresh(date: refreshDate)
            _ = await (gurbani, hukamnama)

            let rotationBoundary = RotationSchedule.nextBoundary(
                after: refreshDate,
                frequency: preferences.frequency
            )
            let nextDay = Calendar.current.date(
                byAdding: .day,
                value: 1,
                to: Calendar.current.startOfDay(for: refreshDate)
            ) ?? rotationBoundary
            let nextRefresh = min(rotationBoundary, nextDay)
            let delay = max(1, nextRefresh.timeIntervalSinceNow + 0.5)

            do {
                try await Task.sleep(for: .seconds(delay))
            } catch {
                return
            }
        }
    }

    @ViewBuilder
    private var contentUnavailable: some View {
        switch gurbaniService.state {
        case .loading:
            stateCard {
                ProgressView()
                    .tint(NitVaakTheme.moss)
                Text("Preparing Gurbani…")
                    .font(.subheadline)
                    .foregroundStyle(NitVaakTheme.secondaryInk)
            }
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
