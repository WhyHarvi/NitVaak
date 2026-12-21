import SwiftUI
import XCTest
@testable import NitVaak

@MainActor
final class HukamnamaReminderTests: XCTestCase {
    func testTurningOnAsksOnceThenSchedulesAtTheChosenTime() async {
        let center = StubCenter(allowed: nil, grants: true)
        let reminder = makeReminder(center)
        XCTAssertFalse(reminder.isOn)
        await reminder.setOn(true)
        XCTAssertTrue(reminder.isOn)
        XCTAssertEqual(center.requests, 1)
        XCTAssertEqual(center.scheduled, ["7:0"])
        await reminder.setMinutes(21 * 60 + 5)
        XCTAssertEqual(center.scheduled, ["7:0", "21:5"])
    }

    func testRefusalTurnsItBackOffAndSaysWhy() async {
        let center = StubCenter(allowed: nil, grants: false)
        let reminder = makeReminder(center)
        await reminder.setOn(true)
        XCTAssertFalse(reminder.isOn)
        XCTAssertTrue(reminder.isBlocked)
        XCTAssertEqual(center.scheduled, [])
    }

    func testTurningOffCancelsAndChangingTheTimeWhileOffSchedulesNothing() async {
        let center = StubCenter(allowed: true, grants: true)
        let reminder = makeReminder(center)
        await reminder.setOn(true)
        await reminder.setOn(false)
        await reminder.setMinutes(600)
        XCTAssertEqual(center.requests, 0)
        XCTAssertEqual(center.cancelled, 1)
        XCTAssertEqual(center.scheduled, ["7:0"])
    }

    func testChoicesAreRemembered() async {
        let defaults = makeDefaults()
        let reminder = HukamnamaReminder(center: StubCenter(allowed: true, grants: true), defaults: defaults)
        await reminder.setOn(true)
        await reminder.setMinutes(0)
        let reopened = HukamnamaReminder(center: StubCenter(allowed: true, grants: true), defaults: defaults)
        XCTAssertTrue(reopened.isOn)
        XCTAssertEqual(reopened.minutes, 0)
    }

    func testPublishingTimeIsShownOnThePhonesClock() throws {
        let day = try XCTUnwrap(HukamnamaDay.date(from: "2026-12-20"))
        let toronto = HukamnamaReminder.usualPublishingTime(in: try XCTUnwrap(TimeZone(identifier: "America/Toronto")), on: day)
        XCTAssertTrue(toronto.contains("45"), toronto)
        let amritsar = HukamnamaReminder.usualPublishingTime(in: HukamnamaDay.timeZone, on: day)
        XCTAssertTrue(amritsar.contains("9:15"), amritsar)
    }

    private func makeReminder(_ center: StubCenter) -> HukamnamaReminder {
        HukamnamaReminder(center: center, defaults: makeDefaults())
    }

    private func makeDefaults() -> UserDefaults {
        let name = "HukamnamaReminderTests.\(UUID().uuidString)"
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: name) }
        return UserDefaults(suiteName: name)!
    }
}

private final class StubCenter: ReminderCenter, @unchecked Sendable {
    private var allowed: Bool?
    private let grants: Bool
    private(set) var requests = 0
    private(set) var cancelled = 0
    private(set) var scheduled: [String] = []

    init(allowed: Bool?, grants: Bool) {
        self.allowed = allowed
        self.grants = grants
    }

    func isAllowed() async -> Bool? { allowed }
    func requestPermission() async -> Bool {
        requests += 1
        allowed = grants
        return grants
    }
    func schedule(hour: Int, minute: Int) async { scheduled.append("\(hour):\(minute)") }
    func cancel() async { cancelled += 1 }
}

/// Set TEST_RUNNER_WIDGET_SNAPSHOT_DIR to also write the pictures out for review.
@MainActor
final class SharingAndLockScreenRenderingTests: XCTestCase {
    /// Ordinary days, a salok with its pauri, and the longest of the last 60 days.
    func testSharePicturesHoldTheWholeText() throws {
        let days: [(String, String, String, String, Int)] = [
            ("2026-12-20", "M34", "50SK", "NS8G", 694),
            ("2026-12-19", "AGU", "6ND3", "RKTF", 709),
            ("2026-12-07", "ZKW", "X8ND", "08DT", 594)
        ]
        for (date, shabad, start, end, ang) in days {
            let hukamnama = try resolve(date, shabad, start, end, ang)
            for length in HukamnamaShareLength.allCases {
                for preset in [WidgetDesignPreset.classic, .darbar, .midnight, .neela] {
                    let card = HukamnamaShareCard(hukamnama: hukamnama, design: preset.design, length: length)
                    let image = try XCTUnwrap(card.image())
                    XCTAssertEqual(image.size.width, HukamnamaShareCard.width, accuracy: 1)
                    XCTAssertGreaterThanOrEqual(image.size.height, HukamnamaShareCard.minimumHeight)
                    XCTAssertLessThanOrEqual(image.size.height * image.scale, 8_001)
                    XCTAssertTrue([.none, .noneSkipLast, .noneSkipFirst].contains(try XCTUnwrap(image.cgImage).alphaInfo),
                                  "transparent corners turn black in some apps")
                    try write(image, "share-\(date)-\(length.rawValue)-\(preset.rawValue)")
                }
            }
        }
    }

    func testEndMarksStayWithTheirWordAndNumber() {
        let line = CompactHukamnamaFace.keepingEndMarks("ਗੁਰਮੁਖਿ ਹਰਿ ਲਹੀਐ ॥੨੧॥੧॥ ਸੁਧੁ")
        XCTAssertEqual(line, "ਗੁਰਮੁਖਿ ਹਰਿ ਲਹੀਐ\u{00A0}॥\u{2060}੨੧॥\u{2060}੧॥ ਸੁਧੁ")
    }

    func testThePictureIsSavedAsAFileNamedForItsDay() throws {
        let hukamnama = try resolve("2026-12-20", "M34", "50SK", "NS8G", 694)
        let file = try XCTUnwrap(HukamnamaShareCard(hukamnama: hukamnama, design: .standard, length: .opening).imageFile())
        XCTAssertEqual(file.url.lastPathComponent, "Hukamnama 2026-12-20.png")
        XCTAssertNotNil(UIImage(contentsOfFile: file.url.path))
    }

    func testLockScreenFaceAtTheSmallestAndLargestSizes() throws {
        let repository = try HukamnamaPassageTests.repository()
        var samples: [(String, [String])] = []
        for (name, id) in [("ang694", "M34"), ("ang666", "3FK"), ("ang709", "G4P")] {
            let shabad = try XCTUnwrap(try repository.shabad(id: id))
            let opening = RotationService.openingLines(from: shabad, startingLineID: nil, endingLineID: nil, limit: 1)
            samples.append((name, opening.map(\.gurmukhi) + [try XCTUnwrap(RotationService.widgetLine(from: shabad)).gurmukhi]))
        }
        // The Shabad whose shortest line is the longest of all.
        var worst = ""
        for index in 0..<(try repository.totalShabadCount()) {
            guard let shabad = try repository.shabad(at: index), let line = RotationService.widgetLine(from: shabad) else { continue }
            if line.gurmukhi.count > worst.count { worst = line.gurmukhi }
        }
        samples.append(("worst", [worst]))
        samples.append(("empty", ["Open NitVaak to load it"]))
        for (name, lines) in samples {
            for (sizeName, size) in [("small", CGSize(width: 153, height: 68)), ("large", CGSize(width: 172, height: 76))] {
                for font in [GurbaniFontOption.system, .tiro, .notoSerif] {
                    let renderer = ImageRenderer(content: LockScreenHukamnamaFace(
                        fontOption: font, lines: lines, detail: name == "empty" ? nil : "Ang 694"
                    )
                    .frame(width: size.width, height: size.height)
                    .padding(8)
                    .background(Color(red: 0.2, green: 0.2, blue: 0.35))
                    .environment(\.colorScheme, .dark))
                    renderer.scale = 3
                    try write(try XCTUnwrap(renderer.uiImage), "lock-\(name)-\(font.rawValue)-\(sizeName)")
                }
            }
        }
    }

    private func resolve(_ date: String, _ shabad: String, _ start: String, _ end: String, _ ang: Int) throws -> ResolvedHukamnama {
        try HukamnamaService(
            hukamnamaRepository: BundledHukamnamaRepository(records: []),
            gurbaniRepository: try HukamnamaPassageTests.repository()
        ).resolve(HukamnamaRecord(
            id: date, date: try XCTUnwrap(HukamnamaDay.date(from: date)), ang: ang,
            startingLineID: start, shabadID: shabad, endingLineID: end, source: .sgpc
        ))
    }

    private func write(_ image: UIImage, _ name: String) throws {
        guard let path = ProcessInfo.processInfo.environment["WIDGET_SNAPSHOT_DIR"] else { return }
        let directory = URL(fileURLWithPath: path, isDirectory: true).appendingPathComponent("share")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try image.pngData()?.write(to: directory.appendingPathComponent("\(name).png"))
    }
}
