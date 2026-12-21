import SwiftData
import SwiftUI

struct HukamnamaHistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var historyService: HukamnamaHistoryService
    @EnvironmentObject private var preferences: PreferencesService
    @Query private var favorites: [FavoriteVerse]
    @State private var sharing: ResolvedHukamnama?
    @State private var visibleMonthKey = String(HukamnamaDay.key(for: .now).prefix(7))

    private let maximumDate = HukamnamaDay.nextBoundary(after: HukamnamaDay.date(from: HukamnamaDay.key(for: .now)) ?? .now)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                calendarCard
                selectedDaySection
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 32)
        }
        .background(NitVaakTheme.canvas.ignoresSafeArea())
        .navigationTitle("History")
        .task {
            await historyService.loadAvailableDates(monthKey: visibleMonthKey)
            await historyService.select(date: historyService.selectedDate)
        }
    }

    private var calendarCard: some View {
        MonthCalendarView(
            availableDateKeys: historyService.availableDatesByMonth[visibleMonthKey] ?? [],
            maximumDate: maximumDate,
            selectedDate: historyService.selectedDate,
            onVisibleMonthChange: { monthKey in
                visibleMonthKey = monthKey
                Task { await historyService.loadAvailableDates(monthKey: monthKey) }
            },
            onSelect: { date in
                Task { await historyService.select(date: date) }
            }
        )
        .padding(16)
        .background(NitVaakTheme.cardSurface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(NitVaakTheme.hairline, lineWidth: 0.75)
        }
        .shadow(color: NitVaakTheme.shadow, radius: 18, y: 8)
    }

    @ViewBuilder
    private var selectedDaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Amritsar's calendar day, matching the calendar grid; the device's timezone
            // would show the previous day anywhere west of India.
            Text(historyService.selectedDate.formatted(
                Date.FormatStyle(timeZone: HukamnamaDay.timeZone).weekday(.wide).month(.wide).day().year()
            ))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(NitVaakTheme.secondaryInk)

            if let resolved = historyService.selected {
                let verse = hukamnamaVerse(resolved)
                ZStack(alignment: .topTrailing) {
                    NavigationLink {
                        VerseDetailView(verse: verse, title: "Hukamnama Sahib", hukamnama: resolved)
                    } label: {
                        GurbaniCard(
                            verse: verse,
                            displayLanguage: preferences.displayLanguage,
                            fontOption: preferences.fontOption,
                            presentation: .featured,
                            eyebrowIcon: "calendar",
                            eyebrowText: "HUKAMNAMA SAHIB"
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Open Hukamnama Sahib\(verse.ang.map { ", Ang \($0)" } ?? "")")
                    .accessibilityHint("Shows the complete Gurbani and selected translation")

                    favoriteButton(for: resolved.shabad.id)
                        .padding(18)
                }

                HStack(spacing: 10) {
                    if let sourceURL = resolved.record.sourceURL {
                        Link(destination: sourceURL) {
                            Label("SGPC verified · Official source", systemImage: "checkmark.seal.fill")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(NitVaakTheme.moss)
                                .frame(minHeight: 44)
                        }
                        .accessibilityHint("Opens the official SGPC webpage")
                    }
                    Spacer(minLength: 0)
                    HukamnamaActionButton(title: "Share Hukamnama", systemImage: "square.and.arrow.up") {
                        sharing = resolved
                    }
                }
                .sheet(item: $sharing) { hukamnama in
                    NavigationStack { HukamnamaShareView(hukamnama: hukamnama) }
                }
            } else {
                stateCard
            }
        }
    }

    @ViewBuilder
    private var stateCard: some View {
        switch historyService.state {
        case .loading:
            card {
                ProgressView()
                    .tint(NitVaakTheme.moss)
                Text("Checking this day’s Hukamnama…")
                    .font(.subheadline)
                    .foregroundStyle(NitVaakTheme.secondaryInk)
            }
        case .available:
            EmptyView()
        case .unavailable(let message):
            card {
                Image(systemName: "sun.horizon")
                    .foregroundStyle(NitVaakTheme.gold)
                VStack(alignment: .leading, spacing: 3) {
                    Text("No verified Hukamnama for this day")
                        .font(.subheadline.weight(.semibold))
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(NitVaakTheme.secondaryInk)
                        .lineLimit(2)
                }
            }
        }
    }

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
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
            FavoriteVerse.toggle(id, in: favorites, modelContext: modelContext)
        } label: {
            Image(systemName: FavoriteVerse.isFavorite(id, in: favorites) ? "heart.fill" : "heart")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(FavoriteVerse.isFavorite(id, in: favorites) ? NitVaakTheme.clay : NitVaakTheme.secondaryInk)
                .frame(width: 44, height: 44)
                .background(NitVaakTheme.cardSurface.opacity(0.94), in: Circle())
                .overlay(Circle().stroke(NitVaakTheme.hairline, lineWidth: 0.75))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(FavoriteVerse.isFavorite(id, in: favorites) ? "Remove from favorites" : "Add to favorites")
    }

    private func hukamnamaVerse(_ resolved: ResolvedHukamnama) -> GurbaniVerse {
        GurbaniVerse(
            shabad: resolved.shabad,
            punjabiMeaning: resolved.record.punjabiExplanation,
            englishMeaning: resolved.record.englishTranslation
        )
    }
}
