import StoreKit
import SwiftUI

/// Paywall screen presenting NitVaak Premium's yearly, monthly and lifetime plans,
/// opened once on first launch, from Settings, and from locked designs in Widget Studio.
///
/// App Review (guideline 3.1.2) requires the paywall itself to show each plan's
/// title, length and billed price, explain auto-renewal, and link to the Terms of
/// Use and Privacy Policy — keep those pieces when restyling this screen.
struct PremiumView: View {
    /// True for the first-launch offer, which ends with a way to carry on without paying.
    var showsContinueFree = false

    @EnvironmentObject private var store: StoreService
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPlan: PremiumPlan = .yearly

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header

                VStack(alignment: .leading, spacing: 16) {
                    benefitRow(
                        icon: "paintpalette",
                        title: "Every widget design",
                        detail: "Darbar, Amrit Vela, Midnight, Ivory & Gold and more, applied to all your widgets in one tap."
                    )
                    benefitRow(
                        icon: "textformat",
                        title: "Gurbani typefaces",
                        detail: "Tiro Gurmukhi, Baloo Paaji and Mukta Mahee, for your widgets and for reading in the app."
                    )
                    benefitRow(
                        icon: "square.dashed",
                        title: "Ornamental frames",
                        detail: "Framed, Illuminated and Manuscript borders, drawn to fit each widget."
                    )
                    benefitRow(
                        icon: "heart",
                        title: "Support ongoing development",
                        detail: "Gurbani itself stays free for everyone — this supports the app around it."
                    )
                }

                purchaseSection

                if showsContinueFree {
                    Button("Continue with Free Version") { dismiss() }
                        .font(.headline)
                        .foregroundStyle(NitVaakTheme.moss)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(NitVaakTheme.hairline)
                        )
                        .buttonStyle(.plain)
                }
            }
            .padding(24)
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Close") { dismiss() }
            }
        }
        .task {
            if store.products.isEmpty { await store.loadProducts() }
        }
        .onChange(of: store.isPremium) { _, isPremium in
            if isPremium { dismiss() }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("ੴ")
                .font(.system(size: 36, design: .serif))
                .foregroundStyle(NitVaakTheme.moss)
                .accessibilityHidden(true)
            Text("NitVaak Premium")
                .font(.system(.title, design: .serif, weight: .semibold))
            Text("Personalize how Gurbani appears throughout your day.")
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var purchaseSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            if store.products.isEmpty {
                if store.purchaseError == nil {
                    ProgressView("Loading…")
                        .frame(maxWidth: .infinity)
                } else {
                    Button("Try Again") {
                        Task { await store.loadProducts() }
                    }
                    .frame(maxWidth: .infinity)
                }
            } else {
                VStack(spacing: 10) {
                    ForEach(PremiumPlan.allCases) { plan in
                        if let product = store.product(for: plan) {
                            planRow(plan, product: product)
                        }
                    }
                }

                if let product = store.product(for: selectedPlan) {
                    purchaseButton(for: product)
                }
            }

            if let notice = store.purchaseNotice {
                Text(notice)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if let error = store.purchaseError {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }

            Text("Yearly and Monthly are auto-renewable subscriptions. Payment is charged to your Apple Account when you confirm the purchase. A subscription renews automatically at the same price for the same period unless it is cancelled at least 24 hours before the current period ends. You can manage or cancel it at any time in your Apple Account settings. Lifetime is a one-time purchase and does not renew.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 6) {
                Button("Restore Purchases") {
                    Task { await store.restorePurchases() }
                }
                .disabled(store.isLoading)
                Text("·").foregroundStyle(.tertiary)
                Link("Terms of Use", destination: AppLinks.termsOfUse)
                Text("·").foregroundStyle(.tertiary)
                Link("Privacy Policy", destination: AppLinks.privacyPolicy)
            }
            .font(.footnote)
            .frame(maxWidth: .infinity)
        }
    }

    private func planRow(_ plan: PremiumPlan, product: Product) -> some View {
        let isSelected = plan == selectedPlan
        return Button {
            selectedPlan = plan
        } label: {
            HStack(spacing: 14) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? NitVaakTheme.moss : Color.secondary)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(plan.title)
                            .font(.headline)
                        if plan == .yearly, let savings = yearlySavingsPercent {
                            Text("Save \(savings)%")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(NitVaakTheme.gold.opacity(0.18), in: Capsule())
                                .foregroundStyle(NitVaakTheme.gold)
                        }
                    }
                    Text(caption(for: plan, product: product))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Text(billedPrice(for: product))
                    .font(.headline)
                    .monospacedDigit()
            }
            .padding(14)
            .background(NitVaakTheme.cardSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(isSelected ? NitVaakTheme.moss : NitVaakTheme.hairline, lineWidth: isSelected ? 1.5 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func purchaseButton(for product: Product) -> some View {
        Button {
            Task { await store.purchase(selectedPlan) }
        } label: {
            HStack {
                Text(selectedPlan.isSubscription
                     ? "Subscribe for \(billedPrice(for: product))"
                     : "Unlock for \(product.displayPrice)")
                    .font(.headline)
                Spacer()
                if store.isLoading {
                    ProgressView().tint(.white)
                }
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(NitVaakTheme.moss, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
        .disabled(store.isLoading)
    }

    private func benefitRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(NitVaakTheme.clay)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }

    /// The amount actually charged, which App Review requires to be the most
    /// prominent price on the paywall: "$19.99/year", "$2.99/month", "$39.99".
    private func billedPrice(for product: Product) -> String {
        guard let period = product.subscription?.subscriptionPeriod else { return product.displayPrice }
        return "\(product.displayPrice)/\(periodLabel(for: period))"
    }

    private func caption(for plan: PremiumPlan, product: Product) -> String {
        switch plan {
        case .yearly:
            let monthly = (product.price / 12).formatted(product.priceFormatStyle)
            return "Just \(monthly)/month, billed yearly"
        case .monthly:
            return "Billed monthly"
        case .lifetime:
            return "One-time purchase, yours forever"
        }
    }

    /// Yearly's discount versus paying monthly for twelve months, if both are loaded.
    private var yearlySavingsPercent: Int? {
        guard let yearly = store.product(for: .yearly)?.price,
              let monthly = store.product(for: .monthly)?.price,
              monthly > 0 else { return nil }
        let ratio = NSDecimalNumber(decimal: yearly / (monthly * 12)).doubleValue
        let percent = Int(((1 - ratio) * 100).rounded(.down))
        return percent > 0 ? percent : nil
    }

    private func periodLabel(for period: Product.SubscriptionPeriod) -> String {
        let unit: String
        switch period.unit {
        case .day: unit = "day"
        case .week: unit = "week"
        case .month: unit = "month"
        case .year: unit = "year"
        @unknown default: unit = "period"
        }
        return period.value == 1 ? unit : "\(period.value) \(unit)s"
    }
}
