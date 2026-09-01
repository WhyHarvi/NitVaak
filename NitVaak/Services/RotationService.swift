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
                let compactText = shabad.lines.prefix(2).map(\.gurmukhi).joined(separator: "\n")
                entries.append(WidgetTimelineEntryPayload(
                    date: date,
                    frequency: frequency,
                    content: WidgetGurbaniPayload(
                        id: shabad.id,
                        gurmukhi: compactText,
                        ang: shabad.ang,
                        sourceLabel: shabad.source
                    )
                ))
                date = RotationSchedule.nextBoundary(after: date, frequency: frequency)
            }
        }
        return WidgetTimelinePayload(generatedAt: generatedAt, entries: entries)
    }

    private func entryCount(for frequency: RotationFrequency) -> Int {
        switch frequency {
        case .hourly: 25
        case .everyThreeHours: 17
        case .daily: 8
        }
    }
}
