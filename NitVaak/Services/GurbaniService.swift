import Foundation
import WidgetKit

@MainActor
final class GurbaniService: ObservableObject {
    enum State: Equatable {
        case loading
        case ready
        case unavailable(String)
    }

    @Published private(set) var state: State = .loading
    @Published private(set) var currentVerse: GurbaniVerse?
    /// A small set of short, already-translated Gurbani excerpts — see
    /// `CuratedVerseRepository`. Populated at init since it's a tiny bundled
    /// JSON resource, not a database query.
    @Published private(set) var translatedVerses: [GurbaniVerse]

    private let repository: GurbaniRepositoryProtocol?
    private let cache: WidgetContentCache
    private let translatedVerseCache: TranslatedVerseWidgetCache

    init(
        bundle: Bundle = .main,
        cache: WidgetContentCache = WidgetContentCache(),
        translatedVerseCache: TranslatedVerseWidgetCache = TranslatedVerseWidgetCache(),
        curatedVerseRepository: CuratedVerseRepositoryProtocol? = nil
    ) {
        self.cache = cache
        self.translatedVerseCache = translatedVerseCache
        translatedVerses = (curatedVerseRepository ?? CuratedVerseRepository(bundle: bundle)).verses()
        guard let url = bundle.url(forResource: SharedConstants.gurbaniDatabaseResourceName, withExtension: "sqlite") else {
            repository = nil
            state = .unavailable(GurbaniDatabaseError.databaseNotFound.localizedDescription)
            return
        }
        do {
            repository = GurbaniRepository(database: try GurbaniDatabase(url: url))
        } catch {
            repository = nil
            state = .unavailable(error.localizedDescription)
        }
    }

    /// The same short verse for a given day everywhere it's shown — Home and
    /// the widget must agree, so both read this rather than picking independently.
    func translatedVerse(for date: Date) -> GurbaniVerse? {
        guard !translatedVerses.isEmpty else { return nil }
        let dayIndex = Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0
        return translatedVerses[dayIndex % translatedVerses.count]
    }

    /// Uses the same catalog and deterministic selector as the Short Gurbani
    /// home-screen widget so Home never shows a different daily excerpt.
    func shortVerse(for date: Date, frequency: RotationFrequency) -> GurbaniVerse? {
        guard let entry = WidgetContentSelector().content(
            for: .small,
            date: date,
            frequency: frequency
        ) else {
            return translatedVerse(for: date)
        }
        return GurbaniVerse(
            id: entry.id,
            gurmukhi: entry.gurmukhiText,
            punjabiMeaning: entry.punjabiTranslation,
            englishMeaning: entry.translation,
            ang: entry.ang,
            raagOrSection: entry.raag,
            source: [entry.source, entry.author].compactMap { $0 }.joined(separator: " · ")
        )
    }

    func refresh(
        date: Date,
        frequency: RotationFrequency,
        contentMode: ContentMode,
        favoriteIDs: [String]
    ) async {
        publishTranslatedVerse(for: date)
        guard let repository else { return }
        state = .loading
        do {
            let result = try await Task.detached(priority: .userInitiated) {
                let rotation = RotationService(repository: repository)
                let candidates = contentMode == .favorites ? favoriteIDs : []
                return (
                    GurbaniVerse(shabad: try rotation.shabad(for: date, frequency: frequency, candidateIDs: candidates)),
                    try rotation.widgetTimeline(generatedAt: date, candidateIDs: candidates)
                )
            }.value
            currentVerse = result.0
            state = .ready
            do {
                try cache.write(result.1)
                WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.widgetKind)
            } catch {
                #if DEBUG
                print("NitVaak widget cache unavailable: \(error.localizedDescription)")
                #endif
            }
        } catch {
            currentVerse = nil
            state = .unavailable(error.localizedDescription)
        }
    }

    private func publishTranslatedVerse(for date: Date) {
        guard let verse = translatedVerse(for: date) else { return }
        let payload = TranslatedVerseWidgetPayload(
            generatedAt: .now,
            content: WidgetGurbaniPayload(
                id: verse.id,
                gurmukhi: verse.gurmukhi,
                ang: verse.ang,
                sourceLabel: verse.source
            ),
            punjabiMeaning: verse.punjabiMeaning,
            englishMeaning: verse.englishMeaning
        )
        do {
            try translatedVerseCache.write(payload)
            WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.translatedVerseWidgetKind)
        } catch {
            #if DEBUG
            print("NitVaak translated verse widget cache unavailable: \(error.localizedDescription)")
            #endif
        }
    }

    func verses(ids: [String]) async -> [GurbaniVerse] {
        let curatedByID = Dictionary(uniqueKeysWithValues: translatedVerses.map { ($0.id, $0) })
        let remainingIDs = ids.filter { curatedByID[$0] == nil }
        let curatedMatches = ids.compactMap { curatedByID[$0] }
        guard let repository, !remainingIDs.isEmpty else { return curatedMatches }
        let corpusMatches = await Task.detached(priority: .userInitiated) {
            remainingIDs.compactMap { id -> GurbaniVerse? in
                guard let shabad = try? repository.shabad(id: id) else { return nil }
                return GurbaniVerse(shabad: shabad)
            }
        }.value
        return curatedMatches + corpusMatches
    }
}
