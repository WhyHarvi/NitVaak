import SwiftUI
import XCTest
@testable import NitVaak

final class CompactHukamnamaLineTests: XCTestCase {
    /// 20 December 2026, Ang 694: heading, ੴ line, then the Hukamnama.
    func testRealHukamnamaStartsAfterHeadingAndInvocation() throws {
        let shabad = try bundledShabad("M34")
        XCTAssertTrue(shabad.lines[1].gurmukhi.hasPrefix("ੴ"), "the fixture should contain its own ੴ line")

        let lines = RotationService.openingLines(from: shabad, startingLineID: "50SK", endingLineID: "NS8G", limit: 5)

        XCTAssertEqual(lines.map(\.id), ["MH50", "BQ7U", "X4Q1", "MYEQ", "FPZ5"])
    }

    func testStaysInsideTheHukamnamasOwnBoundaries() {
        let shabad = fixture(["ਸਲੋਕ ॥", "ਇਕ ॥", "ਪਉੜੀ ॥", "ਦੋ ॥", "ਤਿੰਨ ॥", "ਚਾਰ ॥"])
        let lines = RotationService.openingLines(from: shabad, startingLineID: "2", endingLineID: "4", limit: 5)
        XCTAssertEqual(lines.map(\.gurmukhi), ["ਦੋ ॥", "ਤਿੰਨ ॥"])
    }

    func testInvocationBeforeHeadingIsSkippedAndASingleLineIsKept() {
        let shabad = fixture(["ੴ ਸਤਿਗੁਰ ਪ੍ਰਸਾਦਿ ॥", "ਰਾਗੁ ॥", "ਇਕ ॥"])
        XCTAssertEqual(
            RotationService.openingLines(from: shabad, startingLineID: nil, endingLineID: nil, limit: 5).map(\.gurmukhi),
            ["ਇਕ ॥"]
        )
        XCTAssertEqual(
            RotationService.openingLines(from: fixture(["ਇਕ ॥"]), startingLineID: nil, endingLineID: nil, limit: 5).map(\.gurmukhi),
            ["ਇਕ ॥"]
        )
    }

    /// Phones updating from 1.0 keep their old cache until the app is next opened.
    func testCacheFromVersionOneStillDecodes() throws {
        let json = """
        {"generatedAt":0,"dateKey":"2026-12-20","sourceURL":"https://sgpc.net/",
         "content":{"id":"M34","gurmukhi":"ੴ ਸਤਿਗੁਰ ਪ੍ਰਸਾਦਿ ॥","ang":694,
                    "largeGurmukhi":"ੴ ਸਤਿਗੁਰ ਪ੍ਰਸਾਦਿ ॥\\nਇਕ ॥\\nਦੋ ॥"}}
        """
        let payload = try JSONDecoder().decode(HukamnamaWidgetPayload.self, from: Data(json.utf8))
        XCTAssertNil(payload.openingLines)
        XCTAssertEqual(payload.compactLines, ["ਇਕ ॥", "ਦੋ ॥"])
    }

    func testDateIsTheAmritsarDay() throws {
        let date = try XCTUnwrap(HukamnamaDay.date(from: "2026-12-20"))
        XCTAssertTrue(CompactHukamnamaFace.format(date).contains("20"))
    }

    private func fixture(_ texts: [String]) -> GurbaniShabad {
        let lines = texts.enumerated().map { index, text in
            GurbaniLine(id: "\(index)", gurmukhi: text, sourceText: text, ang: 1, shabadID: "abc", order: index)
        }
        return GurbaniShabad(id: "abc", lines: lines, ang: 1, section: nil, writer: nil, source: "Test")
    }
}

/// Renders the compact widget at real sizes, from the narrowest iPhone up. Set
/// TEST_RUNNER_WIDGET_SNAPSHOT_DIR to also write the PNGs out for review.
@MainActor
final class CompactHukamnamaRenderingTests: XCTestCase {
    func testCompactRendersInEveryDesignTypefaceAndFrame() throws {
        let directory = ProcessInfo.processInfo.environment["WIDGET_SNAPSHOT_DIR"]
            .map { URL(fileURLWithPath: $0, isDirectory: true).appendingPathComponent("compact") }
        if let directory {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }

        var designs = WidgetDesignPreset.allCases.map { ($0.rawValue, $0.design) }
        for font in GurbaniFontOption.allCases {
            for frame in WidgetFrameStyle.allCases {
                designs.append(("\(font.rawValue)-\(frame.rawValue)", WidgetDesign(fontOption: font, frameStyle: frame)))
            }
        }
        let sizes: [(String, WidgetFaceSize, CGSize)] = [
            ("small-se", .small, CGSize(width: 148, height: 148)),
            ("small", .small, CGSize(width: 158, height: 158)),
            ("medium-se", .medium, CGSize(width: 321, height: 148)),
            ("medium", .medium, CGSize(width: 338, height: 158))
        ]
        let texts: [(String, [String])] = [
            ("ang694", try openingLines("M34")),
            ("ang666", try openingLines("3FK")),
            ("longest", try longestOpening())
        ]

        for (textName, lines) in texts {
            for (designName, design) in designs {
                for (sizeName, size, points) in sizes {
                    let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
                    let renderer = ImageRenderer(content: CompactHukamnamaFace(
                        design: design,
                        size: size,
                        lines: lines,
                        ang: 694,
                        date: HukamnamaDay.date(from: "2026-12-20")
                    )
                    .padding(16)
                    .frame(width: points.width, height: points.height)
                    .background { WidgetBackground(design: design) }
                    .clipShape(shape)
                    .containerShape(shape))
                    renderer.scale = 3
                    let image = try XCTUnwrap(renderer.uiImage)
                    XCTAssertEqual(image.size, points)
                    if let directory, let data = image.pngData() {
                        try data.write(to: directory.appendingPathComponent("\(textName)_\(designName)_\(sizeName).png"))
                    }
                }
            }
        }
    }

    private func openingLines(_ id: String) throws -> [String] {
        RotationService.openingLines(from: try bundledShabad(id), startingLineID: nil, endingLineID: nil, limit: 5)
            .map(\.gurmukhi)
    }

    /// The worst case in Sri Guru Granth Sahib Ji: the longest first line.
    private func longestOpening() throws -> [String] {
        let repository = try bundledRepository()
        var longest: [String] = []
        for index in 0..<(try repository.totalShabadCount()) {
            guard let shabad = try repository.shabad(at: index) else { continue }
            let lines = RotationService.openingLines(from: shabad, startingLineID: nil, endingLineID: nil, limit: 5)
                .map(\.gurmukhi)
            if (lines.first?.count ?? 0) > (longest.first?.count ?? 0) { longest = lines }
        }
        return longest
    }
}

private func bundledRepository() throws -> GurbaniRepository {
    let url = try XCTUnwrap(Bundle.main.url(forResource: SharedConstants.gurbaniDatabaseResourceName, withExtension: "sqlite"))
    return GurbaniRepository(database: try GurbaniDatabase(url: url))
}

private func bundledShabad(_ id: String) throws -> GurbaniShabad {
    try XCTUnwrap(try bundledRepository().shabad(id: id))
}
