import Foundation
import WidgetKit

@MainActor
final class DailyHukamnamaService: ObservableObject {
    enum State: Equatable {
        case loading
        case available(fromCache: Bool)
        case unavailable(String)
    }

    @Published private(set) var state: State
    @Published private(set) var current: ResolvedHukamnama?

    private let gurbaniRepository: GurbaniRepositoryProtocol?
    private let remoteRepository: RemoteHukamnamaRepositoryProtocol
    private let recordCache: HukamnamaRecordCache
    private let widgetCache: HukamnamaWidgetCache

    init(
        bundle: Bundle = .main,
        remoteRepository: RemoteHukamnamaRepositoryProtocol? = nil,
        recordCache: HukamnamaRecordCache = HukamnamaRecordCache(),
        widgetCache: HukamnamaWidgetCache = HukamnamaWidgetCache()
    ) {
        self.recordCache = recordCache
        self.widgetCache = widgetCache
        let configuredURL = (bundle.object(forInfoDictionaryKey: SharedConstants.hukamnamaBaseURLInfoKey) as? String)
            .flatMap { $0.isEmpty ? nil : URL(string: $0) }
        self.remoteRepository = remoteRepository ?? RemoteHukamnamaRepository(baseURL: configuredURL)
        if let url = bundle.url(forResource: SharedConstants.gurbaniDatabaseResourceName, withExtension: "sqlite"),
           let database = try? GurbaniDatabase(url: url) {
            gurbaniRepository = GurbaniRepository(database: database)
            state = .loading
        } else {
            gurbaniRepository = nil
            state = .unavailable(GurbaniDatabaseError.databaseNotFound.localizedDescription)
        }
    }

    func refresh(date: Date = .now) async {
        guard let gurbaniRepository else { return }
        state = .loading
        do {
            let record = try await remoteRepository.today()
            guard HukamnamaDay.key(for: record.date) == HukamnamaDay.key(for: date) else {
                throw RemoteHukamnamaError.invalidDate
            }
            let resolved = try await resolve(record, repository: gurbaniRepository)
            try recordCache.save(record)
            publish(resolved, fromCache: false)
        } catch {
            do {
                guard let cached = try recordCache.record(for: date) else { throw error }
                let resolved = try await resolve(cached, repository: gurbaniRepository)
                publish(resolved, fromCache: true)
            } catch {
                current = nil
                state = .unavailable(error.localizedDescription)
            }
        }
    }

    private func resolve(
        _ record: HukamnamaRecord,
        repository: GurbaniRepositoryProtocol
    ) async throws -> ResolvedHukamnama {
        try await Task.detached(priority: .userInitiated) {
            let metadata = BundledHukamnamaRepository(records: [record])
            return try HukamnamaService(
                hukamnamaRepository: metadata,
                gurbaniRepository: repository
            ).resolve(record)
        }.value
    }

    private func publish(_ resolved: ResolvedHukamnama, fromCache: Bool) {
        current = resolved
        state = .available(fromCache: fromCache)
        guard let sourceURL = resolved.record.sourceURL else { return }
        let excerpt = resolved.shabad.lines.prefix(2).map(\.gurmukhi).joined(separator: "\n")
        let payload = HukamnamaWidgetPayload(
            generatedAt: .now,
            dateKey: HukamnamaDay.key(for: resolved.record.date),
            content: WidgetGurbaniPayload(
                id: resolved.shabad.id,
                gurmukhi: excerpt,
                ang: resolved.record.ang,
                sourceLabel: "Today’s Hukamnama · SGPC"
            ),
            sourceURL: sourceURL,
            punjabiExplanation: resolved.record.punjabiExplanation,
            englishTranslation: resolved.record.englishTranslation
        )
        do {
            try widgetCache.write(payload)
            WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.hukamnamaWidgetKind)
        } catch {
            #if DEBUG
            print("NitVaak Hukamnama widget cache unavailable: \(error.localizedDescription)")
            #endif
        }
    }
}
