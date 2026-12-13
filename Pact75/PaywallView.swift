import SwiftUI
import StoreKit

/// Editorial Paper & Wax Seal Paywall with Sticky Above-the-Fold CTA, Restore Purchases & True One-Time Lifetime Unlock.
struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(StoreManager.self) private var store

    enum PlanChoice: String, CaseIterable, Identifiable {
        case yearly
        case lifetime
        case monthly

        var id: String { rawValue }
    }

    @State private var selectedPlan: PlanChoice = .yearly
    @State private var trialAvailable: Bool?
    @State private var statusBanner: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        headerBlock
                        planCards
                        featureChecklist
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 20)
                }

                stickyFooterBar
            }
            .background(PactPalette.paperCanvas.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "common.close")) {
                        dismiss()
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(PactPalette.inkSecondary)
                    .accessibilityIdentifier("paywallCancelButton")
                }
            }
        }
        .preferredColorScheme(.light)
        .task(id: store.yearlyProduct) {
            trialAvailable = nil
            guard let yearly = store.yearlyProduct else { return }
            let eligible = await Self.hasTrial(yearly)
            guard !Task.isCancelled else { return }
            trialAvailable = eligible
        }
        .task {
            if store.products.isEmpty {
                await store.loadProducts()
            }
        }
    }

    static func hasTrial(_ product: Product) async -> Bool {
        guard let subscription = product.subscription,
              let offer = subscription.introductoryOffer, offer.paymentMode == .freeTrial,
              offer.periodCount == 1,
              (offer.period.unit == .week && offer.period.value == 1) ||
              (offer.period.unit == .day && offer.period.value == 7) else { return false }
        return await subscription.isEligibleForIntroOffer
    }

    private var priceTerms: String {
        guard let product = selectedProduct else { return "" }
        switch selectedPlan {
        case .yearly:
            let format = trialAvailable == true ? String(localized: "journal.trial") : String(localized: "journal.year")
            return String(format: format, product.displayPrice)
        case .monthly:
            return String(format: String(localized: "journal.month"), product.displayPrice)
        case .lifetime:
            return String(format: String(localized: "journal.once"), product.displayPrice)
        }
    }

    // MARK: - Editorial Header

    private var headerBlock: some View {
        HStack(alignment: .center, spacing: 14) {
            WaxSealView(size: 56, label: "75", seed: 75)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(localized: "paywall.title"))
                    .font(PactTypography.sectionHeading)
                    .foregroundStyle(PactPalette.inkPrimary)
                    .accessibilityIdentifier("paywallTitle")

                Text(String(localized: "paywall.subtitle"))
                    .font(.subheadline)
                    .foregroundStyle(PactPalette.inkSecondary)
            }
        }
    }

    // MARK: - Pro Feature List

    private var featureChecklist: some View {
        VStack(alignment: .leading, spacing: 10) {
            featureRow(icon: "calendar.badge.checkmark", text: String(localized: "paywall.benefit.fullJourney"))
            featureRow(icon: "square.stack.3d.up.fill", text: String(localized: "paywall.benefit.multiPacts"))
            featureRow(icon: "shield.lefthalf.filled", text: String(localized: "paywall.benefit.pauseShield"))
            featureRow(icon: "doc.plaintext", text: String(localized: "paywall.benefit.export"))
        }
        .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 14, padding: 14)
    }

    private func featureRow(icon: String, text: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(PactPalette.sageForest)
                .frame(width: 22)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(PactPalette.inkPrimary)
            Spacer()
        }
    }

    // MARK: - Plan Selector Cards

    private var planCards: some View {
        VStack(spacing: 10) {
            planCard(
                choice: .yearly,
                title: String(localized: "paywall.plan.yearly"),
                subtitle: trialAvailable == true ? String(localized: "paywall.plan.yearlySubtitle") : String(localized: "journal.annual"),
                price: store.yearlyProduct?.displayPrice ?? "…",
                badge: trialAvailable == true ? String(localized: "paywall.badge.trial") : nil
            )

            planCard(
                choice: .lifetime,
                title: String(localized: "paywall.plan.lifetime"),
                subtitle: String(localized: "paywall.plan.lifetimeSubtitle"),
                price: store.lifetimeProduct?.displayPrice ?? "…",
                badge: String(localized: "paywall.badge.oneTime")
            )

            planCard(
                choice: .monthly,
                title: String(localized: "paywall.plan.monthly"),
                subtitle: String(localized: "paywall.plan.monthlySubtitle"),
                price: store.monthlyProduct?.displayPrice ?? "…",
                badge: nil
            )
        }
    }

    private func planCard(
        choice: PlanChoice,
        title: String,
        subtitle: String,
        price: String,
        badge: String?
    ) -> some View {
        let isSelected = selectedPlan == choice
        return Button {
            PactHaptics.tick()
            selectedPlan = choice
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? PactPalette.waxTerracotta : PactPalette.paperRule)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(PactPalette.inkPrimary)
                        if let badge {
                            Text(badge)
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(choice == .lifetime ? PactPalette.sageForest : PactPalette.waxTerracotta)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(
                                    choice == .lifetime ? PactPalette.sageSoft : PactPalette.waxTerracottaSoft,
                                    in: Capsule()
                                )
                        }
                    }
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(PactPalette.inkSecondary)
                }

                Spacer()

                Text(price)
                    .font(.headline)
                    .monospacedDigit()
                    .foregroundStyle(PactPalette.inkPrimary)
            }
            .paperSheet(
                fill: PactPalette.paperCard,
                border: isSelected ? PactPalette.waxTerracotta : PactPalette.paperRule,
                cornerRadius: 12,
                padding: 13
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("paywallPlan_\(choice.rawValue)")
    }

    // MARK: - Sticky Bottom CTA & Restore (Always Above the Fold)

    private var stickyFooterBar: some View {
        VStack(spacing: 10) {
            Divider().overlay(PactPalette.paperRule)

            if let message = statusBanner ?? store.errorMessage {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(PactPalette.waxTerracotta)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
            }

            if !priceTerms.isEmpty {
                Text(priceTerms)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 18)
                    .accessibilityIdentifier("paywallBillingTerms")
            }

            Button {
                Task { await handlePurchase() }
            } label: {
                HStack(spacing: 8) {
                    if store.isPurchasing {
                        ProgressView().tint(.white)
                    }
                    Text(primaryCTALabel)
                        .font(.headline)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 52)
                .background(PactPalette.waxTerracotta, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .disabled(store.isPurchasing || store.isLoadingProducts || (selectedPlan == .yearly && selectedProduct != nil && trialAvailable == nil))
            .accessibilityIdentifier("paywallPurchaseButton")
            .padding(.horizontal, 20)

            Button(String(localized: "journal.view")) { dismiss() }
                .font(.subheadline).foregroundStyle(PactPalette.inkPrimary)
                .frame(minHeight: 44)
                .accessibilityIdentifier("viewJournalButton")

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) {
                    restoreAction
                    legalLinks
                }.fixedSize(horizontal: true, vertical: false)
                VStack(spacing: 0) {
                    restoreAction
                    legalLinks
                }
            }
            .padding(.horizontal, 12)
        }
        .background(PactPalette.paperCanvas)
    }

    private var restoreAction: some View {
        Button {
            Task { await handleRestore() }
        } label: {
            Text(String(localized: "paywall.restore"))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(PactPalette.inkPrimary)
                .frame(minHeight: 44)
        }
        .accessibilityIdentifier("paywallRestoreButton")
    }

    private var legalLinks: some View {
        HStack(spacing: 16) {
            Link(String(localized: "legal.privacy"), destination: AppConfig.privacyPolicyURL)
                .frame(minWidth: 44, minHeight: 44)
            Link(String(localized: "legal.terms"), destination: AppConfig.termsOfServiceURL)
                .frame(minWidth: 44, minHeight: 44)
        }
        .font(.footnote)
        .foregroundStyle(PactPalette.inkSecondary)
    }

    private var primaryCTALabel: String {
        guard selectedProduct != nil else { return String(localized: "journal.reload") }
        switch selectedPlan {
        case .yearly:
            return trialAvailable == true ? String(localized: "paywall.cta.yearly") : String(localized: "journal.annual")
        case .lifetime:
            return String(localized: "paywall.cta.lifetime")
        case .monthly:
            return String(localized: "paywall.cta.monthly")
        }
    }

    private var selectedProduct: Product? {
        switch selectedPlan {
        case .yearly: return store.yearlyProduct
        case .lifetime: return store.lifetimeProduct
        case .monthly: return store.monthlyProduct
        }
    }

    private func handlePurchase() async {
        statusBanner = nil
        guard let product = selectedProduct else {
            await store.loadProducts()
            if selectedProduct == nil { statusBanner = String(localized: "paywall.productsUnavailable") }
            return
        }
        if selectedPlan == .yearly {
            let eligible = await Self.hasTrial(product)
            guard selectedPlan == .yearly, selectedProduct == product else { return }
            if trialAvailable != eligible {
                trialAvailable = eligible
                return
            }
        }
        if await store.purchase(product) {
            dismiss()
        }
    }

    private func handleRestore() async {
        statusBanner = nil
        let restored = await store.restorePurchases()
        if restored {
            dismiss()
        } else {
            statusBanner = String(localized: "paywall.restoreNoneFound")
        }
    }
}
