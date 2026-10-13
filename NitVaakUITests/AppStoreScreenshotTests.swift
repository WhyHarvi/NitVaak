import XCTest

/// Captures App Store screenshots of the main screens. Run on the iPhone 17 Pro Max
/// simulator (6.9-inch, 1320 × 2868) with the `NitVaakScreenshots` scheme; the images
/// are saved as attachments in the result bundle.
@MainActor
final class AppStoreScreenshotTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testCaptureScreens() throws {
        let app = XCUIApplication()
        app.launch()

        // The Premium offer appears on first launch only.
        let continueFree = app.buttons["Continue with Free Version"]
        if continueFree.waitForExistence(timeout: 8) {
            capture("01-premium-offer")
            continueFree.tap()
        }

        XCTAssertTrue(app.staticTexts["ਨਿਤ ਵਾਕ"].waitForExistence(timeout: 10))
        // Give today's Hukamnama time to arrive from the server.
        sleep(6)
        capture("02-home")

        app.tabBars.buttons["Widgets"].tap()
        XCTAssertTrue(app.navigationBars["Widget Studio"].waitForExistence(timeout: 5))
        sleep(2)
        capture("04-widget-studio")

        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.navigationBars["History"].waitForExistence(timeout: 5))
        sleep(3)
        // Show a past day that has a Hukamnama rather than today's empty state.
        let pastDay = Calendar.current.date(byAdding: .day, value: -2, to: .now)!
        let dayLabel = pastDay.formatted(.dateTime.month(.wide).day())
        let dayCell = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", dayLabel)).firstMatch
        if dayCell.waitForExistence(timeout: 10) {
            dayCell.tap()
            sleep(3)
        }
        capture("05-history")
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
