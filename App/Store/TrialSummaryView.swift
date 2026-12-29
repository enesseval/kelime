import KelimeCore
import KelimeUI
import SwiftUI

/// Shown once when the 3-day free trial ends: what the learner used, what stays, and the way
/// to Pro or on for free. Nothing is deleted.
struct TrialSummaryView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    let request: TrialSummaryRequest
    @State private var showingPaywall = false
    @State private var working = false
    @State private var toast: String?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false
    /// The other languages in this build, for the Pro list.
    @State private var languages: [LanguageCount] = []

    var body: some View {
        content
            .task { languages = await app.read { db in try LanguageDeck.summaries(db: db) } ?? [] }
    }

    private var content: some View {
        VStack(spacing: 0) {
            ReadableScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Image(systemName: "seal.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(Palette.accent)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("DENEME BİTTİ")
                            .font(KelimeFont.ui(12, weight: .bold, relativeTo: .caption))
                            .tracking(1.2)
                            .foregroundStyle(Palette.ink2)
                        Text(TrialSummary.headline(wordsStudied: request.wordsStudied))
                            .font(KelimeFont.english(32, relativeTo: .largeTitle))
                            .tracking(-0.6)
                    }
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(Array(request.tiles.enumerated()), id: \.offset) { index, tile in
                            tileView(tile)
                                .opacity(shown || reduceMotion ? 1 : 0)
                                .offset(y: shown || reduceMotion ? 0 : 10)
                                .animation(reduceMotion ? nil : .easeOut(duration: 0.3).delay(Double(index) * 0.05), value: shown)
                        }
                    }
                    section("Ücretsiz devam eden", items: TrialSummary.freeKept(app.learning), icon: "checkmark.circle.fill", tint: Palette.green)
                    section("Pro ile açılan", items: TrialSummary.proUnlocks(app.learning, languages: languages), icon: "lock.fill", tint: Palette.accent)
                    Text("Verilerin yerinde, hiçbir şey silinmedi.")
                        .font(KelimeFont.ui(13, relativeTo: .footnote))
                        .foregroundStyle(Palette.ink2.opacity(0.7))
                }
                .padding(.horizontal, 24)
                .padding(.top, 36)
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            VStack(spacing: 4) {
                BuyButton(package: app.purchases.annual, title: TrialSummary.primaryTitle(trialEligible: app.purchases.trialEligible),
                          height: 52, working: working) { Task { await buyYearly() } }
                // The price line's place is kept, so the button does not move when the prices come.
                Text(priceLine ?? TrialSummary.priceLine(yearly: "000,00 TL", perMonth: "00,00 TL"))
                    .font(KelimeFont.ui(12, relativeTo: .caption))
                    .foregroundStyle(Palette.ink2)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, 2)
                    .opacity(priceLine == nil ? 0 : 1)
                    .accessibilityHidden(priceLine == nil)
                LegalLinksRow(termsTitle: "Kullanım Koşulları") { Task { await restore() } }
                    .disabled(working)
                Button(TrialSummary.otherPlans) { showingPaywall = true }
                    .font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                    .foregroundStyle(Palette.accent)
                    .frame(maxWidth: .infinity, minHeight: 40)
                Button(TrialSummary.continueFree) { dismiss() }
                    .font(KelimeFont.ui(16, weight: .semibold, relativeTo: .body))
                    .foregroundStyle(Palette.ink2)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .onAppear { shown = true }
        .task { await app.purchases.loadProducts() }
        .toast($toast)
        .trackPaywall(.trialEnded)
        .trackPricesFailed(.trialEnded, active: !showingPaywall)
        .background(Palette.background.ignoresSafeArea())
        .paywallPresentation(isPresented: $showingPaywall) {
            WidgetPaywall(request: AppRouter.PaywallRequest(trigger: .trialEnded)).environment(app)
        }
        .onChange(of: app.purchases.isPurchased) { _, bought in if bought { dismiss() } }
    }

    /// "Sonra yıllık {fiyat} (ayda {fiyat/12}). İstediğin zaman iptal."
    private var priceLine: String? {
        guard let annual = app.purchases.annual, let perMonth = annual.storeProduct.localizedPricePerMonth else { return nil }
        return TrialSummary.priceLine(yearly: annual.storeProduct.localizedPriceString, perMonth: perMonth)
    }

    /// The primary button starts the yearly purchase directly (no paywall in between).
    private func buyYearly() async {
        guard let package = app.purchases.annual else { return }
        working = true
        defer { working = false }
        switch await app.purchases.purchase(package, source: .trialEnded) {
        case .purchased: dismiss()
        case .pending: toast = "Satın alma onay bekliyor"
        case .failed: toast = app.purchases.lastError
        case .cancelled: break
        }
    }

    private func restore() async {
        working = true
        defer { working = false }
        let outcome = await app.purchases.restore()
        let message = app.purchases.restoreMessage(outcome)
        if outcome == .pro {
            // A restored purchase closes this screen, so the message goes to the one below.
            app.pendingToast = message
            dismiss()
        } else {
            toast = message
        }
    }

    private func tileView(_ tile: TrialTile) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(tile.value)
                .font(KelimeFont.english(34, relativeTo: .title))
                .foregroundStyle(Palette.ink)
            Text(tile.label)
                .font(KelimeFont.ui(13, weight: .semibold, relativeTo: .footnote))
                .foregroundStyle(Palette.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func section(_ title: String, items: [String], icon: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(KelimeFont.ui(13, weight: .bold, relativeTo: .footnote))
                .tracking(0.6)
                .foregroundStyle(Palette.ink2)
            ForEach(items, id: \.self) { item in
                HStack(spacing: 10) {
                    Image(systemName: icon).foregroundStyle(tint).frame(width: 22)
                    Text(item).foregroundStyle(Palette.ink)
                }
                .font(KelimeFont.ui(16, weight: .medium, relativeTo: .body))
            }
        }
    }
}
