import XCTest

/// Places the real widgets on a clean simulator's Home Screen and Lock Screen and
/// captures them. Run after `AppStoreScreenshotTests`, which picks the design.
@MainActor
final class AppStoreWidgetScreenshotTests: XCTestCase {
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUpWithError() throws {
        continueAfterFailure = true
    }

    /// Pages in NitVaak's widget gallery: NitVaak S M L, Hukamnama M L, Compact S M, Short Gurbani S M L.
    func testCaptureHomeScreen() throws {
        XCUIDevice.shared.press(.home)
        sleep(2)
        addHomeWidget(galleryPage: 0)
        addHomeWidget(galleryPage: 7)
        addHomeWidget(galleryPage: 6)
        XCUIDevice.shared.press(.home)
        sleep(4)
        capture("home-widgets")
    }

    func testAddLockScreenWidgets() throws {
        XCUIDevice.shared.press(.home)
        sleep(1)
        XCUIDevice.shared.perform(NSSelectorFromString("pressLockButton"))
        sleep(2)
        XCUIDevice.shared.press(.home)
        sleep(2)
        point(0.5, 0.5).press(forDuration: 2)
        sleep(3)
        springboard.buttons["Customize"].firstMatch.tap()
        sleep(3)
        point(0.5, 0.788).tap()
        sleep(3)
        springboard.swipeUp()
        sleep(1)
        springboard.descendants(matching: .any).matching(NSPredicate(format: "label == 'NitVaak'")).firstMatch.tap()
        sleep(3)
        // The second page is Today's Hukamnama; tapping its preview adds it.
        point(0.85, 0.72).press(forDuration: 0.05, thenDragTo: point(0.15, 0.72))
        sleep(2)
        point(0.5, 0.71).tap()
        sleep(3)
        // Short Gurbani fills the other half of the row.
        point(0.85, 0.72).press(forDuration: 0.05, thenDragTo: point(0.15, 0.72))
        sleep(2)
        point(0.5, 0.71).tap()
        sleep(3)
        point(0.888, 0.475).tap()
        sleep(2)
        point(0.5, 0.445).press(forDuration: 0.05, thenDragTo: point(0.5, 0.95))
        sleep(2)
        point(0.81, 0.034).tap()
        sleep(3)
        let pair = springboard.buttons["Set as Wallpaper Pair"].firstMatch
        if pair.exists { pair.tap() }
        sleep(4)
        point(0.5, 0.4).tap()
        sleep(3)
    }

    func testMoveLockScreenWidgetsUnderClock() throws {
        XCUIDevice.shared.press(.home)
        sleep(1)
        XCUIDevice.shared.perform(NSSelectorFromString("pressLockButton"))
        sleep(2)
        XCUIDevice.shared.press(.home)
        sleep(2)
        point(0.5, 0.5).press(forDuration: 2)
        sleep(3)
        springboard.buttons["Customize"].firstMatch.tap()
        sleep(3)
        capture("lock-before")
        if ProcessInfo.processInfo.environment["MOVE_WIDGETS"] != "0" {
            point(0.5, 0.80).press(forDuration: 1, thenDragTo: point(0.5, 0.33), withVelocity: .slow, thenHoldForDuration: 1)
        }
        sleep(2)
        // Resizing the clock by its corner stops iOS stretching it behind the widgets.
        point(0.913, 0.23).press(forDuration: 0.3, thenDragTo: point(0.913, 0.27), withVelocity: .slow, thenHoldForDuration: 0.5)
        sleep(1)
        capture("lock-resize")
        point(0.913, 0.27).press(forDuration: 0.3, thenDragTo: point(0.913, 0.2), withVelocity: .slow, thenHoldForDuration: 0.5)
        sleep(2)
        capture("lock-moved")
        point(0.81, 0.034).tap()
        sleep(3)
        point(0.5, 0.4).tap()
        sleep(3)
    }

    /// Unlocks first, so old notifications leave the Lock Screen before the capture.
    func testCaptureLockScreen() throws {
        point(0.5, 0.98).press(forDuration: 0.05, thenDragTo: point(0.5, 0.3))
        sleep(2)
        XCUIDevice.shared.press(.home)
        sleep(2)
        XCUIDevice.shared.perform(NSSelectorFromString("pressLockButton"))
        sleep(3)
        XCUIDevice.shared.press(.home)
        sleep(3)
        capture("lock-screen")
    }

    /// Set `hukamnamaReminderMinutes` two or three minutes ahead with `simctl spawn … defaults write` first.
    func testCaptureReminder() throws {
        let app = XCUIApplication()
        app.launch()
        app.buttons["Daily reminder"].tap()
        let toggle = app.switches["Remind me every day"].switches.firstMatch
        toggle.tap()
        sleep(1)
        toggle.tap()
        sleep(2)
        capture("reminder-time")
        XCUIDevice.shared.press(.home)
        sleep(1)
        XCUIDevice.shared.perform(NSSelectorFromString("pressLockButton"))
        let title = springboard.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS 'Take a quiet moment'")).firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 200))
        sleep(2)
        capture("reminder-lock")
    }

    private func addHomeWidget(galleryPage: Int) {
        point(0.5, 0.75).press(forDuration: 2.5)
        sleep(1)
        if springboard.buttons["Edit"].waitForExistence(timeout: 4) { springboard.buttons["Edit"].tap() }
        sleep(1)
        springboard.buttons["Add Widget"].firstMatch.tap()
        sleep(3)
        let search = springboard.searchFields.firstMatch
        if search.waitForExistence(timeout: 6) {
            search.tap()
            search.typeText("NitVaak")
        }
        sleep(3)
        springboard.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'NitVaak'"))
            .allElementsBoundByIndex.last { $0.isHittable && $0.elementType != .searchField && $0.elementType != .icon }?.tap()
        sleep(3)
        for _ in 0..<galleryPage {
            springboard.swipeLeft()
            usleep(900_000)
        }
        sleep(2)
        capture("gallery-\(galleryPage)")
        springboard.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'"))
            .allElementsBoundByIndex.last { $0.isHittable }?.tap()
        sleep(3)
        if springboard.buttons["Done"].exists { springboard.buttons["Done"].tap() }
        sleep(3)
    }

    private func point(_ x: Double, _ y: Double) -> XCUICoordinate {
        springboard.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
