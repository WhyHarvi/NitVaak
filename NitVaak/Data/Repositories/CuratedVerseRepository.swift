import Foundation

/// Loads a small bundled set of short (two lines or fewer), verified Gurbani
/// excerpts that already carry Punjabi and English meanings — unlike the main
/// Shabad OS corpus, which ships Gurmukhi only. Sourced once at dev time from
/// BaniDB (api.banidb.com), which draws on the same public-domain Guru Granth
/// Sahib text; the app never fetches this over the network.
protocol CuratedVerseRepositoryProtocol: Sendable {
    func verses() -> [GurbaniVerse]
}

final class CuratedVerseRepository: CuratedVerseRepositoryProtocol, @unchecked Sendable {
    private let bundledVerses: [GurbaniVerse]

    init(bundle: Bundle = .main) {
        guard let url = bundle.url(forResource: SharedConstants.translatedVerseResourceName, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let records = try? JSONDecoder().decode([CuratedVerseRecord].self, from: data) else {
            bundledVerses = []
            return
        }
        bundledVerses = records.map(\.verse)
    }

    func verses() -> [GurbaniVerse] { bundledVerses }
}

private struct CuratedVerseRecord: Decodable {
    let id: String
    let gurmukhi: String
    let punjabiMeaning: String?
    let englishMeaning: String?
    let ang: Int?
    let source: String?
    let writer: String?

    var verse: GurbaniVerse {
        GurbaniVerse(
            id: id,
            gurmukhi: gurmukhi,
            punjabiMeaning: punjabiMeaning,
            englishMeaning: englishMeaning,
            ang: ang,
            raagOrSection: nil,
            source: [source, writer].compactMap { $0 }.joined(separator: " · ")
        )
    }
}
