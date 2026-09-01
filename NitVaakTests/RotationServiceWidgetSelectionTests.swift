import XCTest
@testable import NitVaak

final class RotationServiceWidgetSelectionTests: XCTestCase {
    func testWidgetLineAlwaysSkipsFirstAndKeepsCompleteText() throws {
        let shabad = fixture(lines: [
            line("first", text: "ਪਹਿਲੀ ਪੰਕਤੀ ॥", order: 1),
            line("second", text: "ਲੰਮੀ; ਪਰ ਪੂਰੀ ਦੂਜੀ ਪੰਕਤੀ ॥", order: 2),
            line("third", text: "ਛੋਟੀ ਪੂਰੀ ਪੰਕਤੀ ॥", order: 3)
        ])

        let selected = try XCTUnwrap(RotationService.widgetLine(from: shabad))
        XCTAssertEqual(selected.id, "third")
        XCTAssertEqual(selected.gurmukhi, "ਛੋਟੀ ਪੂਰੀ ਪੰਕਤੀ ॥")
    }

    func testWidgetLineRejectsIncompleteCandidates() throws {
        let shabad = fixture(lines: [
            line("first", text: "ਪਹਿਲੀ ਪੰਕਤੀ ॥", order: 1),
            line("cut", text: "ਅਧੂਰੀ ਪੰਕਤੀ", order: 2),
            line("complete", text: "ਪੂਰੀ; ਪੰਕਤੀ ॥", order: 3)
        ])
        XCTAssertEqual(RotationService.widgetLine(from: shabad)?.id, "complete")
    }

    func testLargeWidgetSelectsThreeCompleteLinesAndRestoresReadingOrder() {
        let shabad = fixture(lines: [
            line("first", text: "ਇਹ ਪਹਿਲੀ ਪੰਕਤੀ ਹਮੇਸ਼ਾ ਛੱਡਣੀ ਹੈ ॥", order: 1),
            line("long", text: "ਇਹ ਥੋੜ੍ਹੀ ਲੰਮੀ ਪਰ ਪੂਰੀ ਪੰਕਤੀ ਹੈ ॥", order: 2),
            line("cut", text: "ਇਹ ਅਧੂਰੀ ਪੰਕਤੀ ਹੈ", order: 3),
            line("short", text: "ਛੋਟੀ ਪੰਕਤੀ ॥", order: 4),
            line("medium", text: "ਵਿਚਕਾਰਲੀ ਪੂਰੀ ਪੰਕਤੀ ॥", order: 5),
            line("longest", text: "ਇਹ ਸਭ ਤੋਂ ਲੰਮੀ ਪੂਰੀ ਪੰਕਤੀ ਹੈ ਜੋ ਨਹੀਂ ਚੁਣੀ ਜਾਣੀ ॥", order: 6)
        ])

        let selected = RotationService.widgetLines(from: shabad, limit: 3)

        XCTAssertEqual(selected.map(\.id), ["long", "short", "medium"])
        XCTAssertTrue(selected.allSatisfy { $0.gurmukhi.hasSuffix("॥") })
    }

    private func fixture(lines: [GurbaniLine]) -> GurbaniShabad {
        GurbaniShabad(id: "abc", lines: lines, ang: 1, section: "Test", writer: "Test", source: "Test")
    }

    private func line(_ id: String, text: String, order: Int) -> GurbaniLine {
        GurbaniLine(id: id, gurmukhi: text, sourceText: text, ang: 1, shabadID: "abc", order: order)
    }
}
