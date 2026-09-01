import XCTest
@testable import NitVaak

@MainActor
final class GurbaniServiceTests: XCTestCase {
    func testTranslatedVerseIsDeterministicForTheSameDay() {
        let service = makeService(verseCount: 3)
        let date = Date(timeIntervalSince1970: 1_788_225_300)

        let first = service.translatedVerse(for: date)
        let second = service.translatedVerse(for: date)

        XCTAssertNotNil(first)
        XCTAssertEqual(first, second)
    }

    func testTranslatedVerseCyclesAcrossConsecutiveDays() {
        let service = makeService(verseCount: 3)
        let day = Date(timeIntervalSince1970: 1_788_225_300)
        let nextDay = day.addingTimeInterval(86_400)

        XCTAssertNotEqual(service.translatedVerse(for: day), service.translatedVerse(for: nextDay))
    }

    func testNoTranslatedVersesReturnsNil() {
        let service = makeService(verseCount: 0)
        XCTAssertNil(service.translatedVerse(for: .now))
    }

    private func makeService(verseCount: Int) -> GurbaniService {
        let verses = (0..<verseCount).map { index in
            GurbaniVerse(
                id: "verse-\(index)",
                gurmukhi: "ਗੁਰਮੁਖੀ \(index)",
                punjabiMeaning: "ਪੰਜਾਬੀ \(index)",
                englishMeaning: "English \(index)",
                ang: index,
                raagOrSection: nil,
                source: nil
            )
        }
        return GurbaniService(curatedVerseRepository: MockCuratedVerseRepository(mockVerses: verses))
    }
}

private struct MockCuratedVerseRepository: CuratedVerseRepositoryProtocol {
    let mockVerses: [GurbaniVerse]
    func verses() -> [GurbaniVerse] { mockVerses }
}
