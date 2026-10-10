import StoreKit
import StoreKitTest
import XCTest
@testable import NitVaak

@MainActor
final class StoreServiceTests: XCTestCase {
    private static let suiteName = "StoreServiceTests"
    private var session: SKTestSession!
    private var storage: SharedStorage!

    override func setUpWithError() throws {
        // The suite persists between runs; a leftover isPremium would make every
        // "starts locked" assertion fail.
        UserDefaults().removePersistentDomain(forName: Self.suiteName)
        storage = SharedStorage(suiteName: Self.suiteName)
        storage.widgetDesign = .standard

        session = try SKTestSession(configurationFileNamed: "NitVaak")
        session.disableDialogs = true
        session.clearTransactions()
    }

    override func tearDownWithError() throws {
        session.clearTransactions()
        session = nil
        storage = nil
        UserDefaults().removePersistentDomain(forName: Self.suiteName)
    }

    func testPlanProductIDsRoundTrip() {
        for plan in PremiumPlan.allCases {
            XCTAssertEqual(PremiumPlan(productID: plan.productID), plan)
        }
        XCTAssertNil(PremiumPlan(productID: "com.harvi.NitVaak.unknown"))
        XCTAssertFalse(PremiumPlan.lifetime.isSubscription)
        XCTAssertTrue(PremiumPlan.yearly.isSubscription)
        XCTAssertTrue(PremiumPlan.monthly.isSubscription)
    }

    func testAllPlansLoadFromStoreKitConfiguration() async throws {
        let store = StoreService(storage: storage)
        try await waitUntil(message: "all three products should load") {
            store.products.count == PremiumPlan.allCases.count
        }
        XCTAssertEqual(store.product(for: .yearly)?.type, .autoRenewable)
        XCTAssertEqual(store.product(for: .monthly)?.type, .autoRenewable)
        XCTAssertEqual(store.product(for: .lifetime)?.type, .nonConsumable)
        XCTAssertEqual(store.product(for: .yearly)?.subscription?.subscriptionPeriod.unit, .year)
        XCTAssertEqual(store.product(for: .monthly)?.subscription?.subscriptionPeriod.unit, .month)
        XCTAssertEqual(
            store.product(for: .yearly)?.subscription?.subscriptionGroupID,
            store.product(for: .monthly)?.subscription?.subscriptionGroupID,
            "yearly and monthly must share a subscription group so users can switch without paying twice"
        )
    }

    func testPurchasingPremiumSubscriptionUnlocksEntitlement() async throws {
        let store = StoreService(storage: storage)

        try await waitUntil(message: "product should load from the local StoreKit configuration") {
            store.product(for: .monthly) != nil
        }
        XCTAssertFalse(store.isPremium)

        _ = try await session.buyProduct(identifier: PremiumPlan.monthly.productID)

        try await waitUntil(message: "entitlement should become active after purchase") {
            store.isPremium
        }
        XCTAssertEqual(store.activePlan, .monthly)
        XCTAssertTrue(storage.isPremium, "StoreService should mirror the entitlement into SharedStorage for the widget to read")
        XCTAssertEqual(storage.effectiveWidgetDesign, .standard, "user hasn't picked a premium design yet, so the standard design should still be effective")

        storage.widgetDesign = WidgetDesignPreset.midnight.design
        XCTAssertEqual(storage.effectiveWidgetDesign, WidgetDesignPreset.midnight.design, "once premium, the chosen design should take effect")
    }

    func testLifetimePurchaseUnlocksEntitlement() async throws {
        let store = StoreService(storage: storage)
        try await waitUntil(message: "lifetime product should load") {
            store.product(for: .lifetime) != nil
        }

        _ = try await session.buyProduct(identifier: PremiumPlan.lifetime.productID)

        try await waitUntil(message: "lifetime purchase should unlock premium") {
            store.isPremium
        }
        XCTAssertEqual(store.activePlan, .lifetime)
        XCTAssertFalse(store.hasRedundantSubscription)
        XCTAssertTrue(storage.isPremium)
    }

    func testLifetimeWinsOverSubscriptionAndFlagsRedundantSubscription() async throws {
        let store = StoreService(storage: storage)
        try await waitUntil(message: "products should load") {
            store.products.count == PremiumPlan.allCases.count
        }

        _ = try await session.buyProduct(identifier: PremiumPlan.yearly.productID)
        _ = try await session.buyProduct(identifier: PremiumPlan.lifetime.productID)
        await store.refreshEntitlement()

        XCTAssertEqual(store.activePlan, .lifetime)
        XCTAssertTrue(store.hasRedundantSubscription, "a lifetime owner still paying for a subscription should be told to cancel it")
    }

    func testExpiredSubscriptionRemovesEntitlement() async throws {
        let store = StoreService(storage: storage)
        try await waitUntil(message: "product should load") {
            store.product(for: .monthly) != nil
        }
        _ = try await session.buyProduct(identifier: PremiumPlan.monthly.productID)
        try await waitUntil(message: "subscription should unlock premium") { store.isPremium }

        try session.expireSubscription(productIdentifier: PremiumPlan.monthly.productID)
        await store.refreshEntitlement()

        XCTAssertFalse(store.isPremium)
        XCTAssertNil(store.activePlan)
        XCTAssertFalse(storage.isPremium, "the widget's cached flag must be cleared when the subscription lapses")
    }

    func testRefundedPurchaseRemovesEntitlement() async throws {
        let store = StoreService(storage: storage)
        try await waitUntil(message: "lifetime product should load") {
            store.product(for: .lifetime) != nil
        }
        let transaction = try await session.buyProduct(identifier: PremiumPlan.lifetime.productID)
        try await waitUntil(message: "lifetime should unlock premium") { store.isPremium }

        try session.refundTransaction(identifier: UInt(transaction.id))
        await store.refreshEntitlement()

        XCTAssertFalse(store.isPremium)
        XCTAssertFalse(storage.isPremium)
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
