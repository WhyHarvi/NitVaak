import Foundation

/// Shared, offline-first storage for the curated widget-safe Gurbani dataset.
/// The widget can always fall back to its bundled copy; the App Group cache is
/// reserved for a future remote sync and user selection.
final class GurbaniWidgetStore: @unchecked Sendable {
    private enum Key { static let selectedID = "selectedShortGurbaniID" }

    private let repository: ShortGurbaniRepository
    private let cacheURL: URL?
    private let defaults: UserDefaults?

    init(
        bundle: Bundle = .main,
        repository: ShortGurbaniRepository? = nil,
        cacheURL: URL? = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: SharedConstants.appGroupIdentifier)?
            .appendingPathComponent(SharedConstants.shortGurbaniWidgetCacheFilename),
        defaults: UserDefaults? = UserDefaults(suiteName: SharedConstants.appGroupIdentifier)
    ) {
        self.repository = repository ?? ShortGurbaniRepository(bundle: bundle)
        self.cacheURL = cacheURL
        self.defaults = defaults
    }

    func all() -> [ShortGurbani] {
        if let cached = cached(), !cached.isEmpty { return cached }
        return repository.all()
    }

    func today(_ date: Date = .now) -> ShortGurbani? {
        repository.deterministicEntry(in: all(), for: date)
    }

    func selected() -> ShortGurbani? {
        guard let id = defaults?.string(forKey: Key.selectedID) else { return nil }
        return all().first { $0.id == id }
    }

    func select(id: String?) {
        defaults?.set(id, forKey: Key.selectedID)
    }

    func replaceCache(with entries: [ShortGurbani]) throws {
        guard !entries.isEmpty,
              Set(entries.map(\.id)).count == entries.count,
              entries.allSatisfy(\.isValid) else {
            throw ShortGurbaniRepositoryError.invalidDataset
        }
        guard let cacheURL else { throw WidgetContentCacheError.appGroupUnavailable }
        try JSONEncoder().encode(entries).write(
            to: cacheURL,
            options: [.atomic, .completeFileProtectionUnlessOpen]
        )
    }

    private func cached() -> [ShortGurbani]? {
        guard let cacheURL,
              let data = try? Data(contentsOf: cacheURL) else { return nil }
        let entries = ShortGurbaniRepository.decodeAndValidate(data)
        return entries.isEmpty ? nil : entries
    }
}
