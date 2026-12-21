import Foundation
import StoreKit
import WidgetKit

/// The ways to buy NitVaak Premium. Every plan unlocks exactly the same features;
/// they differ only in how the user pays.
enum PremiumPlan: String, CaseIterable, Identifiable {
    case yearly
    case monthly
    case lifetime

    var id: String { rawValue }

    /// Must match the product IDs created in App Store Connect (and in the local
    /// StoreKit configuration file used for simulator testing). Yearly and monthly
    /// are auto-renewable subscriptions in the "NitVaak Premium" group; lifetime
    /// is a non-consumable.
    var productID: String {
        switch self {
        case .yearly: "com.harvi.NitVaak.premium.yearly"
        case .monthly: "com.harvi.NitVaak.premium.monthly"
        case .lifetime: "com.harvi.NitVaak.premium.lifetime"
        }
    }

    var title: String {
        switch self {
        case .yearly: "Yearly"
        case .monthly: "Monthly"
        case .lifetime: "Lifetime"
        }
    }

    var isSubscription: Bool { self != .lifetime }

    init?(productID: String) {
        guard let plan = Self.allCases.first(where: { $0.productID == productID }) else { return nil }
        self = plan
    }
}

/// Handles NitVaak Premium purchases — yearly and monthly auto-renewable
/// subscriptions plus a one-time lifetime unlock — for premium widget designs and
/// Gurbani typefaces.
///
/// `isPremium` is derived live from StoreKit's own entitlement state, the correct
/// source of truth for the main app. Every change is also mirrored into
/// `SharedStorage` (App Group) because the widget extension can't afford to call
/// StoreKit on every timeline refresh — it reads the cached flag instead.
@MainActor
final class StoreService: ObservableObject {
    @Published private(set) var isPremium: Bool
    /// The plan granting premium, preferring lifetime over a subscription when both are owned.
    @Published private(set) var activePlan: PremiumPlan?
    /// True when the user owns lifetime but still has an auto-renewing subscription
    /// they're paying for and should cancel.
    @Published private(set) var hasRedundantSubscription = false
    @Published private(set) var products: [PremiumPlan: Product] = [:]
    @Published private(set) var isLoading = false
    @Published var purchaseError: String?
    /// Non-error status for the user, e.g. a purchase awaiting Ask to Buy approval.
    @Published var purchaseNotice: String?

    private let storage: SharedStorage
    private var transactionListenerTask: Task<Void, Never>?

    init(storage: SharedStorage = .shared) {
        self.storage = storage
        self.isPremium = storage.isPremium
        guard FeatureFlags.purchasesEnabled else { return }
        transactionListenerTask = Task { [weak self] in
            await self?.observeTransactionUpdates()
        }
        Task { [weak self] in
            await self?.loadProducts()
            await self?.refreshEntitlement()
        }
    }

    deinit {
        transactionListenerTask?.cancel()
    }

    func product(for plan: PremiumPlan) -> Product? {
        products[plan]
    }

    func loadProducts() async {
        do {
            let loaded = try await Product.products(for: PremiumPlan.allCases.map(\.productID))
            products = Dictionary(uniqueKeysWithValues: loaded.compactMap { product in
                PremiumPlan(productID: product.id).map { ($0, product) }
            })
            if products.isEmpty {
                purchaseError = "NitVaak Premium isn't available right now. Please try again later."
            }
        } catch {
            purchaseError = error.localizedDescription
        }
    }

    func purchase(_ plan: PremiumPlan) async {
        guard let product = products[plan] else { return }
        isLoading = true
        purchaseError = nil
        purchaseNotice = nil
        defer { isLoading = false }

        do {
            switch try await product.purchase() {
            case .success(.verified(let transaction)):
                await transaction.finish()
            case .success(.unverified(_, let error)):
                purchaseError = "The App Store couldn't verify this purchase. \(error.localizedDescription)"
            case .pending:
                purchaseNotice = "Your purchase is waiting for approval. Premium unlocks automatically once it's approved."
            case .userCancelled:
                break
            @unknown default:
                break
            }
            await refreshEntitlement()
        } catch {
            purchaseError = error.localizedDescription
        }
    }

    func restorePurchases() async {
        isLoading = true
        purchaseError = nil
        purchaseNotice = nil
        defer { isLoading = false }
        do {
            try await AppStore.sync()
        } catch StoreKitError.userCancelled {
            return
        } catch {
            purchaseError = error.localizedDescription
        }
        await refreshEntitlement()
        if !isPremium && purchaseError == nil {
            purchaseNotice = "No previous NitVaak Premium purchase was found for this Apple Account."
        }
    }

    private func observeTransactionUpdates() async {
        for await update in Transaction.updates {
            if case .verified(let transaction) = update {
                await transaction.finish()
            }
            await refreshEntitlement()
        }
    }

    func refreshEntitlement() async {
        var ownedPlans: Set<PremiumPlan> = []
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result,
                  transaction.revocationDate == nil,
                  !transaction.isUpgraded,
                  let plan = PremiumPlan(productID: transaction.productID) else { continue }
            ownedPlans.insert(plan)
        }

        activePlan = [PremiumPlan.lifetime, .yearly, .monthly].first(where: ownedPlans.contains)
        hasRedundantSubscription = ownedPlans.contains(.lifetime) && ownedPlans.contains(where: \.isSubscription)

        let active = activePlan != nil
        guard active != isPremium || active != storage.isPremium else { return }
        isPremium = active
        storage.isPremium = active
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.widgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.translatedVerseWidgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.hukamnamaWidgetKind)
        WidgetCenter.shared.reloadTimelines(ofKind: SharedConstants.compactHukamnamaWidgetKind)
    }
}
