import XCTest
@testable import NitVaak

final class GurmukhiConverterTests: XCTestCase {
    func testOfficialShabadOSExamples() {
        XCTAssertEqual(ShabadOSGurmukhiConverter.toUnicode("Koj"), "ਖੋਜ")
        XCTAssertEqual(ShabadOSGurmukhiConverter.toUnicode("ihr"), "ਹਿਰ")
        XCTAssertEqual(
            ShabadOSGurmukhiConverter.toUnicode("su bYiT iekMqR ]578]"),
            "ਸੁ ਬੈਠਿ ਇਕੰਤ੍ਰ ॥੫੭੮॥"
        )
    }
}

