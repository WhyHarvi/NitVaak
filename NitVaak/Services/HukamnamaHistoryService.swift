import Foundation

/// Lets the user browse any past verified Hukamnama by date. Deliberately
/// separate from `DailyHukamnamaService`: browsing history must never write
/// `HukamnamaWidgetCache`, which stays exclusively "today"'s — otherwise the
/// Home/Lock Screen widget could end up showing a day the user was just
/// looking at instead of today's Hukamnama.
@MainActor
final class HukamnamaHistoryService: ObservableObject {
    enum State: Equatable {
        case loading
        case available
        case unavailable(String)
    }

    @Published private(set) var availableDatesByMonth: [String: Set<String>] = [:]
    @Published private(set) var selectedDate: Date
    @Published private(set) var state: State = .loading
    @Published private(set) var selected: ResolvedHukamnama?

    private let gurbaniRepository: GurbaniRepositoryProtocol?
    private let remoteRepository: RemoteHukamnamaRepositoryProtocol
    private let recordCache: HukamnamaRecordCache

    init(
        bundle: Bundle = .main,
        remoteRepository: RemoteHukamnamaRepositoryProtocol? = nil,
        gurbaniRepository: GurbaniRepositoryProtocol? = nil,
        recordCache: HukamnamaRecordCache = HukamnamaRecordCache(),
        initialDate: Date = .now
    ) {
        self.recordCache = recordCache
        self.selectedDate = initialDate
        let configuredURL = (bundle.object(forInfoDictionaryKey: SharedConstants.hukamnamaBaseURLInfoKey) as? String)
            .flatMap { $0.isEmpty ? nil : URL(string: $0) }
        self.remoteRepository = remoteRepository ?? RemoteHukamnamaRepository(baseURL: configuredURL)
        if let gurbaniRepository {
            self.gurbaniRepository = gurbaniRepository
        } else if let url = bundle.url(forResource: SharedConstants.gurbaniDatabaseResourceName, withExtension: "sqlite"),
                  let database = try? GurbaniDatabase(url: url) {
            self.gurbaniRepository = GurbaniRepository(database: database)
        } else {
            self.gurbaniRepository = nil
        }
    }

    func loadAvailableDates(forMonth date: Date) async {
        await loadAvailableDates(monthKey: String(HukamnamaDay.key(for: date).prefix(7)))
    }

    /// `monthKey` is a plain "yyyy-MM" calendar month, independent of any
    /// timezone — the caller (the calendar UI) supplies it directly from the
    /// visible month's components rather than through a `Date` conversion,
    /// which would risk shifting across a day/month boundary once reformatted
    /// against `HukamnamaDay`'s Amritsar timezone.
    func loadAvailableDates(monthKey: String) async {
        if availableDatesByMonth[monthKey] != nil { return }
        var dates = try? await remoteRepository.availableDates(inMonth: monthKey)
        let cachedInMonth = recordCache.cachedDateKeys().filter { $0.hasPrefix(monthKey) }
        dates = (dates ?? []).union(cachedInMonth)
        availableDatesByMonth[monthKey] = dates
    }

    func select(date: Date) async {
        guard let gurbaniRepository else { return }
        selectedDate = date
        state = .loading
        selected = nil
        do {
            let record: HukamnamaRecord
            if let cached = recordCache.record(for: date) {
                record = cached
            } else {
                record = try await remoteRepository.hukamnama(for: date)
                try recordCache.save(record)
            }
            let resolved = try await resolve(record, repository: gurbaniRepository)
            selected = resolved
            state = .available
        } catch {
            state = .unavailable(error.localizedDescription)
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
}
