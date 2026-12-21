import Foundation

protocol RemoteHukamnamaRepositoryProtocol: Sendable {
    func today() async throws -> HukamnamaRecord
    func latest() async throws -> HukamnamaRecord
    func hukamnama(for date: Date) async throws -> HukamnamaRecord
    func availableDates(inMonth monthKey: String) async throws -> Set<String>
}

enum RemoteHukamnamaError: LocalizedError, Equatable {
    case endpointNotConfigured
    case insecureEndpoint
    case invalidResponse
    case unavailable
    case payloadTooLarge
    case recordNotVerified
    case invalidDate
    case invalidSource
    case datasetMismatch(String)

    var errorDescription: String? {
        switch self {
        case .endpointNotConfigured: "The NitVaak Hukamnama service has not been configured."
        case .insecureEndpoint: "The Hukamnama service must use HTTPS."
        case .invalidResponse: "The Hukamnama service returned an invalid response."
        case .unavailable: "No verified Hukamnama is available for this day yet."
        case .payloadTooLarge: "The Hukamnama metadata response was unexpectedly large."
        case .recordNotVerified: "The Hukamnama service did not mark this record as verified."
        case .invalidDate: "The Hukamnama service returned an invalid date."
        case .invalidSource: "The Hukamnama service returned an invalid source reference."
        case .datasetMismatch(let version): "The Hukamnama was verified against Shabad OS \(version), not the bundled corpus."
        }
    }
}

/// Reads `/v2`, which includes Hukamnamas made of several corpus entries. App 1.0 reads
/// `/v1`, which leaves those out.
final class RemoteHukamnamaRepository: RemoteHukamnamaRepositoryProtocol, @unchecked Sendable {
    private let baseURL: URL?
    private let session: URLSession

    init(baseURL: URL?, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.session = session
    }

    func today() async throws -> HukamnamaRecord {
        try await fetchRecord(path: "v2/hukamnama/today")
    }

    /// The most recently verified Hukamnama regardless of date — used as a
    /// fallback when nothing is verified for today yet.
    func latest() async throws -> HukamnamaRecord {
        try await fetchRecord(path: "v2/hukamnama/latest")
    }

    func hukamnama(for date: Date) async throws -> HukamnamaRecord {
        try await fetchRecord(path: "v2/hukamnama/\(HukamnamaDay.key(for: date))")
    }

    func availableDates(inMonth monthKey: String) async throws -> Set<String> {
        guard let baseURL else { throw RemoteHukamnamaError.endpointNotConfigured }
        guard baseURL.scheme?.lowercased() == "https" else { throw RemoteHukamnamaError.insecureEndpoint }
        var components = URLComponents(url: baseURL.appending(path: "v2/hukamnama/available"), resolvingAgainstBaseURL: false)
        components?.queryItems = [URLQueryItem(name: "month", value: monthKey)]
        guard let url = components?.url else { throw RemoteHukamnamaError.invalidResponse }
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.cachePolicy = .reloadRevalidatingCacheData
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw RemoteHukamnamaError.invalidResponse
        }
        guard data.count <= 65_536 else { throw RemoteHukamnamaError.payloadTooLarge }
        let payload = try JSONDecoder().decode(AvailableDatesResponse.self, from: data)
        return Set(payload.dates)
    }

    private func fetchRecord(path: String) async throws -> HukamnamaRecord {
        guard let baseURL else { throw RemoteHukamnamaError.endpointNotConfigured }
        guard baseURL.scheme?.lowercased() == "https" else { throw RemoteHukamnamaError.insecureEndpoint }
        let url = baseURL.appending(path: path)
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.cachePolicy = .reloadRevalidatingCacheData
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw RemoteHukamnamaError.invalidResponse }
        if http.statusCode == 404 { throw RemoteHukamnamaError.unavailable }
        guard http.statusCode == 200 else { throw RemoteHukamnamaError.invalidResponse }
        guard data.count <= 65_536 else { throw RemoteHukamnamaError.payloadTooLarge }
        let payload = try JSONDecoder().decode(APIRecord.self, from: data)
        return try payload.domainRecord()
    }
}

private struct AvailableDatesResponse: Decodable {
    let month: String
    let dates: [String]
}

private struct APIRecord: Decodable {
    let id: String
    let status: String
    let date: String
    let ang: Int
    let shabadId: String
    let startLineId: String
    let endLineId: String
    let source: String
    let sourceURL: URL
    let datasetVersion: String
    let verifiedAt: Date
    let punjabiExplanation: String?
    let englishTranslation: String?

    private enum CodingKeys: String, CodingKey {
        case id, status, date, ang, shabadId, startLineId, endLineId
        case source, sourceURL, datasetVersion, verifiedAt
        case punjabiExplanation, englishTranslation
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(String.self, forKey: .id)
        status = try values.decode(String.self, forKey: .status)
        date = try values.decode(String.self, forKey: .date)
        ang = try values.decode(Int.self, forKey: .ang)
        shabadId = try values.decode(String.self, forKey: .shabadId)
        startLineId = try values.decode(String.self, forKey: .startLineId)
        endLineId = try values.decode(String.self, forKey: .endLineId)
        source = try values.decode(String.self, forKey: .source)
        sourceURL = try values.decode(URL.self, forKey: .sourceURL)
        datasetVersion = try values.decode(String.self, forKey: .datasetVersion)
        punjabiExplanation = try values.decodeIfPresent(String.self, forKey: .punjabiExplanation)
        englishTranslation = try values.decodeIfPresent(String.self, forKey: .englishTranslation)
        let timestamp = try values.decode(String.self, forKey: .verifiedAt)
        let fractionalFormatter = ISO8601DateFormatter()
        fractionalFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let standardFormatter = ISO8601DateFormatter()
        guard let parsed = fractionalFormatter.date(from: timestamp) ?? standardFormatter.date(from: timestamp) else {
            throw RemoteHukamnamaError.invalidResponse
        }
        verifiedAt = parsed
    }

    func domainRecord() throws -> HukamnamaRecord {
        guard status == "verified" else { throw RemoteHukamnamaError.recordNotVerified }
        guard source == HukamnamaSource.sgpc.rawValue,
              sourceURL.scheme?.lowercased() == "https",
              sourceURL.host?.lowercased() == "sgpc.net" else {
            throw RemoteHukamnamaError.invalidSource
        }
        guard datasetVersion == SharedConstants.datasetVersion else {
            throw RemoteHukamnamaError.datasetMismatch(datasetVersion)
        }
        guard let resolvedDate = HukamnamaDay.date(from: date) else {
            throw RemoteHukamnamaError.invalidDate
        }
        let punjabi = try validatedTranslation(punjabiExplanation, language: .punjabi)
        let english = try validatedTranslation(englishTranslation, language: .english)
        return HukamnamaRecord(
            id: id,
            date: resolvedDate,
            ang: ang,
            startingLineID: startLineId,
            shabadID: shabadId,
            endingLineID: endLineId,
            source: .sgpc,
            sourceURL: sourceURL,
            fetchedAt: verifiedAt,
            datasetVersion: datasetVersion,
            punjabiExplanation: punjabi,
            englishTranslation: english
        )
    }

    private enum TranslationLanguage { case punjabi, english }

    private func validatedTranslation(_ value: String?, language: TranslationLanguage) throws -> String? {
        guard let value else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.utf8.count <= 100_000 else {
            throw RemoteHukamnamaError.invalidResponse
        }
        let containsExpectedScript = trimmed.unicodeScalars.contains { scalar in
            switch language {
            case .punjabi: (0x0A00...0x0A7F).contains(scalar.value)
            case .english: (0x0041...0x005A).contains(scalar.value) || (0x0061...0x007A).contains(scalar.value)
            }
        }
        guard containsExpectedScript else { throw RemoteHukamnamaError.invalidResponse }
        return trimmed
    }
}
