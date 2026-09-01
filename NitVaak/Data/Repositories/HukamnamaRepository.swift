import Foundation

protocol HukamnamaRepositoryProtocol: Sendable {
    func hukamnama(for date: Date) throws -> HukamnamaRecord?
    func latestHukamnama() throws -> HukamnamaRecord?
}

final class BundledHukamnamaRepository: HukamnamaRepositoryProtocol, @unchecked Sendable {
    private let records: [HukamnamaRecord]
    private let calendar: Calendar

    init(bundle: Bundle = .main, calendar: Calendar = .current) throws {
        guard let url = bundle.url(forResource: SharedConstants.hukamnamaResourceName, withExtension: "json") else {
            records = []
            self.calendar = calendar
            return
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        records = try decoder.decode([HukamnamaRecord].self, from: Data(contentsOf: url)).sorted { $0.date < $1.date }
        self.calendar = calendar
    }

    init(records: [HukamnamaRecord], calendar: Calendar = .current) {
        self.records = records.sorted { $0.date < $1.date }
        self.calendar = calendar
    }

    func hukamnama(for date: Date) throws -> HukamnamaRecord? {
        records.first { calendar.isDate($0.date, inSameDayAs: date) }
    }

    func latestHukamnama() throws -> HukamnamaRecord? {
        records.last
    }
}

