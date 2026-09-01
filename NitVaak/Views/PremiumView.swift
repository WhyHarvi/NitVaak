import StoreKit
import SwiftUI

/// Paywall screen presenting the NitVaak Premium subscription. Not yet reachable
/// from Settings — SettingsView will present this once the color theme / font
/// pickers it gates are wired in.
struct PremiumView: View {
    @EnvironmentObject private var store: StoreService
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header

                VStack(alignment: .leading, spacing: 16) {
                    benefitRow(
                        icon: "paintpalette",
                        title: "Widget color themes",
                        detail: "Midnight, Ivory & Gold, and Dusk Rose for your Home and Lock Screen widgets."
                    )
                    benefitRow(
                        icon: "textformat",
                        title: "Gurbani typefaces",
                        detail: "Baloo Paaji and Mukta Mahee, in addition to the default serif."
                    )
                    benefitRow(
                        icon: "heart",
                        title: "Support ongoing development",
                        detail: "Gurbani itself stays free for everyone — this supports the app around it."
                    )
                }

                purchaseSection

                if let error = store.purchaseError {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
            .padding(24)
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
        if let product = store.premiumProduct {
            Button {
                Task { await store.purchase() }
            } label: {
                HStack {
                    Text("Subscribe — \(product.displayPrice)/\(periodLabel(for: product))")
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
        } else {
            ProgressView("Loading…")
                .frame(maxWidth: .infinity)
        }

        Button("Restore Purchases") {
            Task { await store.restorePurchases() }
        }
        .font(.footnote)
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

    private func periodLabel(for product: Product) -> String {
        guard let unit = product.subscription?.subscriptionPeriod.unit else { return "" }
        switch unit {
        case .day: return "day"
        case .week: return "week"
        case .month: return "month"
        case .year: return "year"
        @unknown default: return "period"
        }
    }
}
