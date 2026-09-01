import Foundation

enum HukamnamaServiceError: LocalizedError, Equatable {
    case recordHasNoReference(String)
    case unresolvedShabad(String)
    case startingLineMismatch(String)
    case endingLineMismatch(String)
    case angMismatch(expected: Int, actual: Int?)
    case boundaryOrderMismatch
    case developmentRecordNotDisplayable

    var errorDescription: String? {
        switch self {
        case .recordHasNoReference(let id): "Hukamnama record \(id) has no Gurbani reference."
        case .unresolvedShabad(let id): "The referenced Shabad \(id) does not exist in the verified corpus."
        case .startingLineMismatch(let id): "The starting line \(id) is not in the resolved Shabad."
        case .endingLineMismatch(let id): "The ending line \(id) is not in the resolved Shabad."
        case .angMismatch(let expected, let actual): "The Hukamnama says Ang \(expected), but the resolved Shabad starts on Ang \(actual.map(String.init) ?? "unknown")."
        case .boundaryOrderMismatch: "The Hukamnama ending line occurs before its starting line."
        case .developmentRecordNotDisplayable: "Development Hukamnama metadata cannot be displayed as a real Hukamnama."
        }
    }
}

final class HukamnamaService: @unchecked Sendable {
    private let hukamnamaRepository: HukamnamaRepositoryProtocol
    private let gurbaniRepository: GurbaniRepositoryProtocol

    init(hukamnamaRepository: HukamnamaRepositoryProtocol, gurbaniRepository: GurbaniRepositoryProtocol) {
        self.hukamnamaRepository = hukamnamaRepository
        self.gurbaniRepository = gurbaniRepository
    }

    func hukamnama(for date: Date) throws -> ResolvedHukamnama? {
        guard let record = try hukamnamaRepository.hukamnama(for: date) else { return nil }
        return try resolve(record)
    }

    func resolve(_ record: HukamnamaRecord) throws -> ResolvedHukamnama {
        guard record.source != .development else { throw HukamnamaServiceError.developmentRecordNotDisplayable }

        let shabad: GurbaniShabad?
        if let shabadID = record.shabadID {
            shabad = try gurbaniRepository.shabad(id: shabadID)
        } else if let lineID = record.startingLineID {
            shabad = try gurbaniRepository.shabadContaining(lineID: lineID)
        } else {
            throw HukamnamaServiceError.recordHasNoReference(record.id)
        }

        guard let shabad else {
            throw HukamnamaServiceError.unresolvedShabad(record.shabadID ?? record.startingLineID ?? record.id)
        }
        if let startingLineID = record.startingLineID,
           !shabad.lines.contains(where: { $0.id == startingLineID }) {
            throw HukamnamaServiceError.startingLineMismatch(startingLineID)
        }
        if let endingLineID = record.endingLineID,
           !shabad.lines.contains(where: { $0.id == endingLineID }) {
            throw HukamnamaServiceError.endingLineMismatch(endingLineID)
        }
        if let expectedAng = record.ang,
           !shabad.lines.contains(where: { $0.ang == expectedAng }) {
            throw HukamnamaServiceError.angMismatch(expected: expectedAng, actual: shabad.ang)
        }
        if let startingLineID = record.startingLineID,
           let endingLineID = record.endingLineID,
           let startIndex = shabad.lines.firstIndex(where: { $0.id == startingLineID }),
           let endIndex = shabad.lines.firstIndex(where: { $0.id == endingLineID }),
           startIndex > endIndex {
            throw HukamnamaServiceError.boundaryOrderMismatch
        }
        return ResolvedHukamnama(record: record, shabad: shabad)
    }
}
