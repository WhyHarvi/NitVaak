import Foundation

extension HukamnamaWidgetPayload {
    /// What the Hukamnama widgets show for a verified Hukamnama. Nil without a source page.
    init?(resolved: ResolvedHukamnama, now: Date = .now) {
        guard let sourceURL = resolved.record.sourceURL,
              let selectedLine = RotationService.widgetLine(from: resolved.shabad)
                ?? resolved.shabad.lines.dropFirst().first
                ?? resolved.shabad.lines.first else { return nil }
        let largeLines = RotationService.widgetLines(from: resolved.shabad, limit: 3)
        let dateKey = HukamnamaDay.key(for: resolved.record.date)
        self.init(
            generatedAt: now,
            dateKey: dateKey,
            content: WidgetGurbaniPayload(
                id: resolved.shabad.id,
                gurmukhi: selectedLine.gurmukhi,
                ang: resolved.record.ang,
                sourceLabel: dateKey == HukamnamaDay.key(for: now)
                    ? "Today’s Hukamnama · SGPC"
                    : "Most Recent Hukamnama · SGPC",
                largeGurmukhi: (largeLines.isEmpty ? [selectedLine] : largeLines)
                    .map(\.gurmukhi)
                    .joined(separator: "\n")
            ),
            sourceURL: sourceURL,
            punjabiExplanation: resolved.record.punjabiExplanation,
            englishTranslation: resolved.record.englishTranslation,
            openingLines: RotationService.openingLines(
                from: resolved.shabad,
                startingLineID: resolved.record.startingLineID,
                endingLineID: resolved.record.endingLineID,
                limit: 5
            ).map(\.gurmukhi)
        )
    }
}

/// Keeps the Hukamnama widgets current when the app itself isn't opened. Runs in the
/// widget extension: it asks the server for the latest verified Hukamnama, then reads
/// the Gurbani from the database inside the app, exactly as the app does.
final class HukamnamaWidgetUpdater: Sendable {
    private let remoteRepository: RemoteHukamnamaRepositoryProtocol
    private let makeGurbaniRepository: @Sendable () throws -> GurbaniRepositoryProtocol

    init(
        remoteRepository: RemoteHukamnamaRepositoryProtocol,
        makeGurbaniRepository: @escaping @Sendable () throws -> GurbaniRepositoryProtocol
    ) {
        self.remoteRepository = remoteRepository
        self.makeGurbaniRepository = makeGurbaniRepository
    }

    /// For the extension, whose bundle sits at NitVaak.app/PlugIns/NitVaakWidget.appex.
    convenience init(extensionBundle bundle: Bundle) {
        let baseURL = (bundle.object(forInfoDictionaryKey: SharedConstants.hukamnamaBaseURLInfoKey) as? String)
            .flatMap { $0.isEmpty ? nil : URL(string: $0) }
        let databaseURL = bundle.bundleURL
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("\(SharedConstants.gurbaniDatabaseResourceName).sqlite")
        self.init(
            remoteRepository: RemoteHukamnamaRepository(baseURL: baseURL),
            makeGurbaniRepository: { GurbaniRepository(database: try GurbaniDatabase(url: databaseURL)) }
        )
    }

    /// The newest payload available: `cached` when it is already today's, or when the
    /// server can't be reached or has nothing newer.
    func update(_ cached: HukamnamaWidgetPayload?, cache: HukamnamaWidgetCache, now: Date) async -> HukamnamaWidgetPayload? {
        if cached?.dateKey == HukamnamaDay.key(for: now), cached?.openingLines != nil { return cached }
        guard let record = try? await remoteRepository.latest() else { return cached }
        if let cached, cached.openingLines != nil, HukamnamaDay.key(for: record.date) <= cached.dateKey { return cached }
        if let cached, HukamnamaDay.key(for: record.date) < cached.dateKey { return cached }
        guard let gurbaniRepository = try? makeGurbaniRepository(),
              let resolved = try? HukamnamaService(
                hukamnamaRepository: BundledHukamnamaRepository(records: [record]),
                gurbaniRepository: gurbaniRepository
              ).resolve(record),
              let payload = HukamnamaWidgetPayload(resolved: resolved, now: now) else { return cached }
        try? cache.write(payload)
        return payload
    }
}
