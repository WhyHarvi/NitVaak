import Foundation
import StoreKit

/// Handles the single "NitVaak Premium" auto-renewable subscription that unlocks
/// premium widget color themes and Gurbani typefaces.
///
/// `isPremium` here is derived live from StoreKit's own entitlement state, which is
/// the correct source of truth for the main app. The widget extension can't afford
/// to call StoreKit on every timeline refresh, so once the surrounding data-layer
/// work settles, this service should also mirror `isPremium` into `SharedStorage`
/// (App Group) so `NitVaakTimelineProvider` can read a cached flag instead.
@MainActor
final class StoreService: ObservableObject {
    /// Must match the auto-renewable subscription product ID created in App Store
    /// Connect (and in the local StoreKit configuration file used for simulator testing).
    static let premiumSubscriptionProductID = "com.harvi.NitVaak.premium.monthly"

    @Published private(set) var isPremium = false
    @Published private(set) var premiumProduct: Product?
    @Published private(set) var isLoading = false
    @Published var purchaseError: String?

    private var transactionListenerTask: Task<Void, Never>?

    init() {
        transactionListenerTask = Task { [weak self] in
            await self?.observeTransactionUpdates()
        }
        Task { [weak self] in
            await self?.loadProduct()
            await self?.refreshEntitlement()
        }
    }

    deinit {
        transactionListenerTask?.cancel()
    }

    func loadProduct() async {
        do {
            premiumProduct = try await Product.products(for: [Self.premiumSubscriptionProductID]).first
        } catch {
            purchaseError = error.localizedDescription
        }
    }

    func purchase() async {
        guard let premiumProduct else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            let result = try await premiumProduct.purchase()
            if case .success(let verification) = result, case .verified(let transaction) = verification {
                await transaction.finish()
            }
            await refreshEntitlement()
        } catch {
            purchaseError = error.localizedDescription
        }
    }

    func restorePurchases() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await AppStore.sync()
        } catch {
            purchaseError = error.localizedDescription
        }
        await refreshEntitlement()
    }

    private func observeTransactionUpdates() async {
        for await update in Transaction.updates {
            if case .verified(let transaction) = update {
                await transaction.finish()
            }
            await refreshEntitlement()
        }
    }

    private func refreshEntitlement() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if transaction.productID == Self.premiumSubscriptionProductID, transaction.revocationDate == nil {
                active = true
            }
        }
        isPremium = active
    }
}
