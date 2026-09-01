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

    private let repository: GurbaniRepositoryProtocol?
    private let cache: WidgetContentCache

    init(bundle: Bundle = .main, cache: WidgetContentCache = WidgetContentCache()) {
        self.cache = cache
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

    func refresh(
        date: Date,
        frequency: RotationFrequency,
        contentMode: ContentMode,
        favoriteIDs: [String]
    ) async {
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

    func verses(ids: [String]) async -> [GurbaniVerse] {
        guard let repository else { return [] }
        return await Task.detached(priority: .userInitiated) {
            ids.compactMap { id in
                guard let shabad = try? repository.shabad(id: id) else { return nil }
                return GurbaniVerse(shabad: shabad)
            }
        }.value
    }
}
