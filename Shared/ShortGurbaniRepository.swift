import Foundation

enum ShortGurbaniRepositoryError: LocalizedError {
    case resourceMissing
    case invalidDataset

    var errorDescription: String? {
        switch self {
        case .resourceMissing: "The bundled short Gurbani resource is missing."
        case .invalidDataset: "The bundled short Gurbani resource failed integrity checks."
        }
    }
}

protocol ShortGurbaniRepositoryProtocol: Sendable {
    func all() -> [ShortGurbani]
    func random() -> ShortGurbani?
    func randomOneLine() -> ShortGurbani?
    func randomTwoLine() -> ShortGurbani?
    func entry(for id: String) -> ShortGurbani?
    func gurbaniForDate(_ date: Date) -> ShortGurbani?
}

final class ShortGurbaniRepository: ShortGurbaniRepositoryProtocol, @unchecked Sendable {
    private let entries: [ShortGurbani]
    private let calendar: Calendar

    init(bundle: Bundle = .main, calendar: Calendar = .current) {
        self.calendar = calendar
        guard let url = bundle.url(
            forResource: SharedConstants.shortGurbaniResourceName,
            withExtension: "json"
        ), let data = try? Data(contentsOf: url) else {
            entries = []
            return
        }
        entries = Self.decodeAndValidate(data)
    }

    init(data: Data, calendar: Calendar = .current) {
        self.calendar = calendar
        entries = Self.decodeAndValidate(data)
    }

    func all() -> [ShortGurbani] { entries }

    func random() -> ShortGurbani? { entries.randomElement() }

    func randomOneLine() -> ShortGurbani? {
        entries.filter { $0.lineCount == 1 }.randomElement()
    }

    func randomTwoLine() -> ShortGurbani? {
        entries.filter { $0.lineCount == 2 }.randomElement()
    }

    func entry(for id: String) -> ShortGurbani? {
        entries.first { $0.id == id }
    }

    func gurbaniForDate(_ date: Date) -> ShortGurbani? {
        deterministicEntry(in: entries, for: date)
    }

    func deterministicEntry(in candidates: [ShortGurbani], for date: Date) -> ShortGurbani? {
        guard !candidates.isEmpty else { return nil }
        let start = calendar.startOfDay(for: date)
        let reference = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        let day = calendar.dateComponents([.day], from: reference, to: start).day ?? 0
        let index = ((day % candidates.count) + candidates.count) % candidates.count
        return candidates[index]
    }

    static func decodeAndValidate(_ data: Data) -> [ShortGurbani] {
        guard let decoded = try? JSONDecoder().decode([ShortGurbani].self, from: data),
              !decoded.isEmpty,
              Set(decoded.map(\.id)).count == decoded.count,
              decoded.allSatisfy(\.isValid) else {
            return []
        }
        return decoded
    }
}

