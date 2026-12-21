import XCTest

/// Captures the App Store screenshots. Run on a clean iPhone 17 Pro Max simulator
/// (6.9-inch, 1320 × 2868) with the `NitVaakScreenshots` scheme; the images are saved
/// as attachments in the result bundle. `Release/Screenshots/build.py` adds the captions.
@MainActor
final class AppStoreScreenshotTests: XCTestCase {
    private let app = XCUIApplication()
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testCaptureAppScreens() throws {
        app.launch()
        XCTAssertTrue(app.staticTexts["ਨਿਤ ਵਾਕ"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.staticTexts["Today’s Hukamnama"].waitForExistence(timeout: 30))
        sleep(2)
        capture("home")

        app.buttons["Share Hukamnama"].tap()
        XCTAssertTrue(app.navigationBars["Share Hukamnama"].waitForExistence(timeout: 5))
        app.buttons["Darbar design"].tap()
        sleep(3)
        capture("share")
        app.buttons["Close"].tap()

        app.buttons["Daily reminder"].tap()
        let toggle = app.switches["Remind me every day"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        toggle.switches.firstMatch.tap()
        let allow = springboard.buttons["Allow"]
        if allow.waitForExistence(timeout: 5) { allow.tap() }
        XCTAssertTrue(app.staticTexts["Time"].waitForExistence(timeout: 5))
        sleep(2)
        capture("reminder")
        app.buttons["Done"].tap()

        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Open today’s Hukamnama")).firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Hukamnama Sahib"].waitForExistence(timeout: 5))
        sleep(2)
        capture("reading")
        app.navigationBars.buttons.firstMatch.tap()

        app.tabBars.buttons["Widgets"].tap()
        XCTAssertTrue(app.navigationBars["Widget Studio"].waitForExistence(timeout: 5))
        sleep(2)
        capture("studio-classic")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Darbar design")).firstMatch.tap()
        sleep(4)
        capture("studio-darbar")
        app.segmentedControls.buttons["Lock"].tap()
        sleep(2)
        capture("studio-lock")

        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.navigationBars["History"].waitForExistence(timeout: 5))
        sleep(4)
        capture("history")
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
