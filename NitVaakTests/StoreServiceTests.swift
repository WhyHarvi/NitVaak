import StoreKit
import StoreKitTest
import XCTest
@testable import NitVaak

@MainActor
final class StoreServiceTests: XCTestCase {
    private var session: SKTestSession!

    override func setUpWithError() throws {
        session = try SKTestSession(configurationFileNamed: "NitVaak")
        session.disableDialogs = true
        session.clearTransactions()
    }

    override func tearDownWithError() throws {
        session.clearTransactions()
        session = nil
    }

    func testPurchasingPremiumSubscriptionUnlocksEntitlement() async throws {
        let storage = SharedStorage(suiteName: "StoreServiceTests")
        storage.widgetDesign = .standard
        let store = StoreService(storage: storage)

        try await waitUntil(message: "product should load from the local StoreKit configuration") {
            store.premiumProduct != nil
        }
        XCTAssertFalse(store.isPremium)

        _ = try session.buyProduct(productIdentifier: StoreService.premiumSubscriptionProductID)

        try await waitUntil(message: "entitlement should become active after purchase") {
            store.isPremium
        }
        XCTAssertTrue(storage.isPremium, "StoreService should mirror the entitlement into SharedStorage for the widget to read")
        XCTAssertEqual(storage.effectiveWidgetDesign, .standard, "user hasn't picked a premium design yet, so the standard design should still be effective")

        storage.widgetDesign = WidgetDesignPreset.midnight.design
        XCTAssertEqual(storage.effectiveWidgetDesign, WidgetDesignPreset.midnight.design, "once premium, the chosen design should take effect")
    }

    private func waitUntil(timeout: TimeInterval = 5, message: String, _ condition: () -> Bool) async throws {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        XCTFail("Timed out waiting: \(message)")
    }
}
