import KelimeCore
import SwiftUI

private struct PaywallSourceKey: EnvironmentKey { static let defaultValue: PaywallTrigger = .base }

extension EnvironmentValues {
    /// The trigger of the paywall on screen; its purchase and plan signals carry it as `source`.
    var paywallSource: PaywallTrigger {
        get { self[PaywallSourceKey.self] }
        set { self[PaywallSourceKey.self] = newValue }
    }
}

extension PaywallPlan {
    /// The `plan` value of `paywall.planSelected`.
    var signalName: String {
        switch self {
        case .monthly: "monthly"
        case .annual: "yearly"
        case .lifetime: "lifetime"
        }
    }
}

extension View {
    /// Sets the paywall's source for the views below and sends `paywall.dismissed` (source and
    /// seconds on screen) when it goes away without a purchase.
    func trackPaywall(_ source: PaywallTrigger) -> some View { modifier(PaywallTracking(source: source)) }
}

private struct PaywallTracking: ViewModifier {
    @Environment(AppModel.self) private var app
    let source: PaywallTrigger
    @State private var appeared: Date?
    @State private var boughtBefore = false

    func body(content: Content) -> some View {
        content
            .environment(\.paywallSource, source)
            .onAppear {
                guard appeared == nil else { return }
                appeared = .now
                boughtBefore = app.purchases.isPurchased
            }
            .onDisappear {
                guard let appeared else { return }
                self.appeared = nil
                guard boughtBefore || !app.purchases.isPurchased else { return }
                Analytics.send(.paywallDismissed(source: source, seconds: Date.now.timeIntervalSince(appeared)))
            }
    }
}
