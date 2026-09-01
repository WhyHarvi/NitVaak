import XCTest
@testable import NitVaak

final class GurbaniVerseTranslationTests: XCTestCase {
    func testMeaningFollowsDisplayLanguage() {
        let shabad = GurbaniShabad(
            id: "abc",
            lines: [GurbaniLine(id: "a001", gurmukhi: "ਸਤਿਗੁਰ", sourceText: "siqgur", ang: 1, shabadID: "abc", order: 1)],
            ang: 1,
            section: nil,
            writer: nil,
            source: "Test"
        )
        let verse = GurbaniVerse(
            shabad: shabad,
            punjabiMeaning: "ਪੰਜਾਬੀ ਵਿਆਖਿਆ",
            englishMeaning: "English translation"
        )

        XCTAssertNil(verse.meaning(for: .gurmukhiOnly))
        XCTAssertEqual(verse.meaning(for: .gurmukhiPunjabi), "ਪੰਜਾਬੀ ਵਿਆਖਿਆ")
        XCTAssertEqual(verse.meaning(for: .gurmukhiEnglish), "English translation")
    }
}
