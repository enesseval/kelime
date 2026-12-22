import KelimeCore
import KelimeUI
import SwiftUI

/// "YDS'ye kadar senin planın": the one-time YDS Hazırlık Planı (docs/V1_4_3_PLAN.md §8.3).
struct YDSPlanView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    let source: String
    @State private var working = false
    @State private var toast: String?

    private var purchases: PurchaseManager { app.purchases }
    private var daysLeft: Int { YDSPlan.daysLeft(today: app.clock.today) ?? 0 }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 6) {
                    Text(YDSPlan.kicker)
                        .font(KelimeFont.ui(12, weight: .bold, relativeTo: .caption))
                        .tracking(1.2)
                        .foregroundStyle(Palette.accent)
                    Text(YDSPlan.headline(daysLeft: daysLeft))
                        .font(KelimeFont.english(36, relativeTo: .largeTitle))
                        .tracking(-0.8)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                    Text(YDSPlan.subtitle(daysLeft: daysLeft))
                        .font(KelimeFont.ui(14, relativeTo: .subheadline))
                        .foregroundStyle(Palette.ink2)
                }
                .multilineTextAlignment(.center)
                VStack(spacing: 8) {
                    ForEach(Array(YDSPlan.bullets.enumerated()), id: \.offset) { i, line in
                        HStack(spacing: 12) {
                            Image(systemName: YDSPlan.bulletSymbols[i])
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Palette.accent)
                                .frame(width: 32, height: 32)
                                .background(Palette.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                            Text(line).font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                            Spacer(minLength: 0)
                        }
                        .padding(12)
                        .frame(minHeight: 56)
                        .background(Palette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Palette.line))
                        .accessibilityElement(children: .combine)
                    }
                }
                legalBlock
            }
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 20)
            .padding(.top, 28)
            .padding(.bottom, 12)
            .readableWidth(700)
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) { footer }
        .screenBackground()
        .toast($toast)
        .task {
            await purchases.loadYDSPlan()
            Analytics.signal("ydsplan.shown", ["source": source])
        }
    }

    /// The small print sits at the end of the scroll, so the half sheet keeps room for the content.
    private var legalBlock: some View {
        VStack(spacing: 8) {
            Text(YDSPlan.legal)
                .font(KelimeFont.ui(11, relativeTo: .caption2))
                .foregroundStyle(Palette.ink2)
                .multilineTextAlignment(.center)
            HStack(spacing: 18) {
                Button("Satın alımları geri yükle") { Task { await restore() } }
                Button("Kullanım koşulları") { openURL(Legal.termsURL) }
                Button("Gizlilik") { openURL(Legal.privacyURL) }
            }
            .font(KelimeFont.ui(12, weight: .semibold, relativeTo: .caption))
            .foregroundStyle(Palette.ink2)
            .frame(minHeight: 28)
        }
        .padding(.top, 6)
    }

    private var footer: some View {
        VStack(spacing: 8) {
            if let price = purchases.ydsPlanPrice {
                Text(YDSPlan.priceLine(price))
                    .font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                    .foregroundStyle(Palette.ink)
            }
            Button { Task { await buy() } } label: {
                if working { ProgressView().tint(Palette.onAccent) } else { Text(YDSPlan.buyButton) }
            }
            .buttonStyle(PrimaryButtonStyle(height: 54))
            .disabled(working || purchases.ydsPlanPackage == nil)
            Button(YDSPlan.proLink) {
                Analytics.signal("ydsplan.proTapped", [:])
                dismiss()
                app.router.showPaywall(.ydsplan)
            }
            .font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
            .foregroundStyle(Palette.accent)
            .frame(minHeight: 44)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 6)
        .readableWidth(700)
        .background(Palette.background.ignoresSafeArea())
        .overlay(alignment: .top) { Rectangle().fill(Palette.line).frame(height: 1) }
    }

    private func buy() async {
        working = true
        defer { working = false }
        switch await purchases.purchaseYDSPlan(source: source) {
        case .purchased:
            // The goal becomes YDS with its date, and the lock-screen countdown starts.
            await app.setGoal(YDSPlan.purchaseGoal, source: "ydsplan")
            await app.write(rebuildQueue: false) { db in try Settings.set(.examCountdownOn, true, in: db) }
            app.pendingToast = YDSPlan.purchasedToast
            dismiss()
        case .pending: toast = "Satın alma onay bekliyor"
        case .failed: toast = purchases.lastError
        case .cancelled: break
        }
    }

    private func restore() async {
        working = true
        defer { working = false }
        let outcome = await purchases.restore()
        let message = purchases.restoreMessage(outcome)
        // Not `isPro`: the free trial has it on without anything having been restored.
        if outcome != .none {
            // The plan (or Pro) is back: this page has nothing left to sell.
            app.pendingToast = message
            dismiss()
        } else {
            toast = message
        }
    }
}

/// "Yalnız YDS'ye mi hazırlanıyorsun? YDS planına bak · 149 TL": under the plans of every paywall
/// while the goal is YDS (§8.3).
struct YDSPlanLink: View {
    @Environment(AppModel.self) private var app
    let trigger: PaywallTrigger

    var body: some View {
        if app.ydsOfferVisible, trigger != .ydsplan, trigger != .afterExam, let price = app.purchases.ydsPlanPrice {
            Button(YDSPlan.paywallLink(price: price)) {
                app.router.paywall = nil
                Task {
                    try? await Task.sleep(for: .milliseconds(500))
                    app.router.ydsPlan = AppRouter.YDSPlanRequest(source: "paywall")
                }
            }
            .font(KelimeFont.ui(13, weight: .semibold, relativeTo: .footnote))
            .foregroundStyle(Palette.accent)
            .frame(minHeight: 32)
        }
    }
}
