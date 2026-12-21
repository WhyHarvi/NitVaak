import Foundation

enum RotationServiceError: LocalizedError {
    case emptyCorpus
    case selectionFailed(Int)

    var errorDescription: String? {
        switch self {
        case .emptyCorpus: "The verified Gurbani corpus contains no eligible Shabads."
        case .selectionFailed(let index): "Could not resolve the deterministic Shabad at index \(index)."
        }
    }
}

final class RotationService: @unchecked Sendable {
    private let repository: GurbaniRepositoryProtocol

    init(repository: GurbaniRepositoryProtocol) {
        self.repository = repository
    }

    func shabad(
        for date: Date,
        frequency: RotationFrequency,
        candidateIDs: [String] = []
    ) throws -> GurbaniShabad {
        if !candidateIDs.isEmpty {
            let sortedIDs = candidateIDs.sorted()
            let period = RotationSchedule.periodIndex(for: date, frequency: frequency)
            let index = ((period % sortedIDs.count) + sortedIDs.count) % sortedIDs.count
            guard let shabad = try repository.shabad(id: sortedIDs[index]) else {
                throw RotationServiceError.selectionFailed(index)
            }
            return shabad
        }
        let count = try repository.totalShabadCount()
        guard count > 0 else { throw RotationServiceError.emptyCorpus }
        let period = RotationSchedule.periodIndex(for: date, frequency: frequency)
        let index = ((period % count) + count) % count
        guard let shabad = try repository.shabad(at: index) else {
            throw RotationServiceError.selectionFailed(index)
        }
        return shabad
    }

    func widgetTimeline(generatedAt: Date = .now, candidateIDs: [String] = []) throws -> WidgetTimelinePayload {
        var entries: [WidgetTimelineEntryPayload] = []
        let sortedCandidates = candidateIDs.sorted()
        let availableCount = sortedCandidates.isEmpty ? try repository.totalShabadCount() : sortedCandidates.count
        guard availableCount > 0 else { throw RotationServiceError.emptyCorpus }
        var resolvedByIndex: [Int: GurbaniShabad] = [:]

        for frequency in RotationFrequency.allCases {
            var date = generatedAt
            for _ in 0..<entryCount(for: frequency) {
                let period = RotationSchedule.periodIndex(for: date, frequency: frequency)
                let index = ((period % availableCount) + availableCount) % availableCount
                let shabad: GurbaniShabad
                if let cached = resolvedByIndex[index] {
                    shabad = cached
                } else {
                    let resolved = sortedCandidates.isEmpty
                        ? try repository.shabad(at: index)
                        : try repository.shabad(id: sortedCandidates[index])
                    guard let resolved else { throw RotationServiceError.selectionFailed(index) }
                    resolvedByIndex[index] = resolved
                    shabad = resolved
                }
                guard let selectedLine = Self.widgetLine(from: shabad) else {
                    date = RotationSchedule.nextBoundary(after: date, frequency: frequency)
                    continue
                }
                let largeLines = Self.widgetLines(from: shabad, limit: 3)
                entries.append(WidgetTimelineEntryPayload(
                    date: date,
                    frequency: frequency,
                    content: WidgetGurbaniPayload(
                        id: shabad.id,
                        gurmukhi: selectedLine.gurmukhi,
                        ang: shabad.ang,
                        sourceLabel: shabad.source,
                        punjabiMeaning: selectedLine.punjabiTranslation,
                        englishMeaning: selectedLine.englishTranslation,
                        largeGurmukhi: largeLines.map(\.gurmukhi).joined(separator: "\n"),
                        largePunjabiMeaning: Self.joinedTranslation(largeLines, keyPath: \.punjabiTranslation),
                        largeEnglishMeaning: Self.joinedTranslation(largeLines, keyPath: \.englishTranslation)
                    )
                ))
                date = RotationSchedule.nextBoundary(after: date, frequency: frequency)
            }
        }
        return WidgetTimelinePayload(generatedAt: generatedAt, entries: entries)
    }

    /// A widget excerpt is always one intact line after the opening line. Among
    /// complete candidates, prefer the shortest so small widgets can render it
    /// without truncation. Source order breaks ties deterministically.
    static func widgetLine(from shabad: GurbaniShabad) -> GurbaniLine? {
        widgetLines(from: shabad, limit: 1).first
    }

    /// Selects the shortest intact lines that fit widgets best, then restores
    /// their original order so a multi-line excerpt reads naturally. The ੴ line above
    /// many Shabads is never picked: it is short enough to win every time.
    static func widgetLines(from shabad: GurbaniShabad, limit: Int) -> [GurbaniLine] {
        guard limit > 0 else { return [] }
        // The opening line of each entry is its heading; a Hukamnama from a Vaar has several.
        let headings = Set(Dictionary(grouping: shabad.lines, by: \.shabadID).values.compactMap(\.first?.id))
        let candidates = shabad.lines.filter {
            !headings.contains($0.id)
                && !$0.gurmukhi.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && !$0.gurmukhi.hasPrefix("ੴ")
                && $0.gurmukhi.trimmingCharacters(in: .whitespacesAndNewlines).hasSuffix("॥")
        }
        return candidates.sorted {
            let lhsCount = $0.gurmukhi.count
            let rhsCount = $1.gurmukhi.count
            return lhsCount == rhsCount ? $0.order < $1.order : lhsCount < rhsCount
        }
        .prefix(limit)
        .sorted { $0.order < $1.order }
    }

    /// The first lines of a Hukamnama in their original, unbroken order. Skips the
    /// heading (its opening line, such as "ਧਨਾਸਰੀ ਮਹਲਾ ੪") and any ੴ line around it,
    /// which the compact widget shows separately.
    static func openingLines(
        from shabad: GurbaniShabad,
        startingLineID: String?,
        endingLineID: String?,
        limit: Int
    ) -> [GurbaniLine] {
        let start = shabad.lines.firstIndex { $0.id == startingLineID } ?? shabad.lines.startIndex
        let end = shabad.lines.lastIndex { $0.id == endingLineID } ?? shabad.lines.endIndex - 1
        guard limit > 0, start <= end else { return [] }
        let isInvocation = { (line: GurbaniLine) in line.gurmukhi.hasPrefix("ੴ") }
        let passage = shabad.lines[start...end].filter {
            !$0.gurmukhi.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        let body = passage.drop(while: isInvocation).dropFirst().drop(while: isInvocation)
        return Array((body.isEmpty ? passage[...] : body).prefix(limit))
    }

    private static func joinedTranslation(
        _ lines: [GurbaniLine],
        keyPath: KeyPath<GurbaniLine, String?>
    ) -> String? {
        let translations = lines.compactMap { line -> String? in
            guard let value = line[keyPath: keyPath]?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !value.isEmpty else { return nil }
            return value
        }
        return translations.isEmpty ? nil : translations.joined(separator: "\n")
    }

    private func entryCount(for frequency: RotationFrequency) -> Int {
        switch frequency {
        case .hourly: 25
        case .everyThreeHours: 17
        case .daily: 8
        }
    }
}
