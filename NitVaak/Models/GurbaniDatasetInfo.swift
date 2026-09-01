import Foundation

struct GurbaniDatasetInfo: Codable, Hashable {
    let source: String
    let version: String
    let releaseDate: String
    let expectedByteCount: Int
    let upstreamURL: String
}

