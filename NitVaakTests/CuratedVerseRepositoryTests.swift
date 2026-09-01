import XCTest
@testable import NitVaak

final class CuratedVerseRepositoryTests: XCTestCase {
    func testBundledVersesLoadWithBothTranslationsAndAtMostTwoLines() {
        let verses = CuratedVerseRepository().verses()

        XCTAssertFalse(verses.isEmpty)
        for verse in verses {
            XCTAssertFalse(verse.gurmukhi.isEmpty, "verse \(verse.id) has no Gurmukhi text")
            XCTAssertLessThanOrEqual(
                verse.gurmukhi.components(separatedBy: "\n").count, 2,
                "verse \(verse.id) has more than two lines"
            )
            XCTAssertNotNil(verse.punjabiMeaning, "verse \(verse.id) is missing a Punjabi meaning")
            XCTAssertNotNil(verse.englishMeaning, "verse \(verse.id) is missing an English meaning")
            XCTAssertFalse(verse.punjabiMeaning?.isEmpty ?? true)
            XCTAssertFalse(verse.englishMeaning?.isEmpty ?? true)
        }
    }

    func testVerseIDsAreUnique() {
        let verses = CuratedVerseRepository().verses()
        XCTAssertEqual(Set(verses.map(\.id)).count, verses.count)
    }

    func testMissingResourceProducesAnEmptyListInsteadOfCrashing() {
        let repository = CuratedVerseRepository(bundle: Bundle(for: BundleToken.self))
        XCTAssertEqual(repository.verses(), [])
    }
}

private final class BundleToken {}
