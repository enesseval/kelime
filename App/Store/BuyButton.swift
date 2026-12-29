import KelimeCore
import KelimeUI
import RevenueCat
import SwiftUI

/// The buy button of the paywalls and of the trial-ended page. Without prices it shows that they
/// are loading, or tries again; the button itself keeps its height and place.
struct BuyButton: View {
    @Environment(AppModel.self) private var app
    let package: Package?
    /// The button's words once the prices are here.
    let title: String
    var height: CGFloat = 54
    var working = false
    let buy: () -> Void

    var body: some View {
        let purchases = app.purchases
        let state = BuyButtonState(hasSelected: package != nil, hasAny: !purchases.packages.isEmpty, phase: purchases.priceLoad.phase)
        // The line comes above the button: the footer is anchored at the bottom, so the button stays.
        VStack(spacing: 8) {
            if state == .failed {
                Text(BuyButtonState.failedLine)
                    .font(KelimeFont.ui(13, relativeTo: .footnote))
                    .foregroundStyle(Palette.ink2)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button {
                if state == .failed { Task { await purchases.loadProducts() } } else { buy() }
            } label: {
                if working {
                    ProgressView().tint(Palette.onAccent)
                } else {
                    switch state {
                    case .loading:
                        HStack(spacing: 8) {
                            ProgressView().tint(Palette.ink2)
                            line(BuyButtonState.loadingTitle)
                        }
                    case .failed: line(BuyButtonState.retryTitle)
                    case .ready, .planMissing: line(title)
                    }
                }
            }
            .buttonStyle(BuyButtonStyle(height: height, muted: state == .loading || state == .planMissing))
            .disabled(working || state == .loading || state == .planMissing)
        }
    }

    private func line(_ text: String) -> some View {
        Text(text).lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal, 12)
    }
}

/// `PrimaryButtonStyle`, with a grey look for a button that cannot be pressed yet.
private struct BuyButtonStyle: ButtonStyle {
    let height: CGFloat
    let muted: Bool

    func makeBody(configuration: ButtonStyleConfiguration) -> some View {
        configuration.label
            .font(KelimeFont.ui(16, weight: .semibold, relativeTo: .body))
            .foregroundStyle(muted ? Palette.ink2 : Palette.onAccent)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(muted ? Palette.surface2 : Palette.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .contentShape(Rectangle())
    }
}

/// Counts `paywall.pricesFailed` for one opening of a page.
private struct PricesFailedTracking: ViewModifier {
    @Environment(AppModel.self) private var app
    let source: PaywallTrigger
    /// False while another paywall covers this page.
    let active: Bool
    @State private var report = PricesFailedReport()

    func body(content: Content) -> some View {
        // Only failures that happen while the page is open: an earlier one (the launch load) is
        // tried again when the page opens, and that answer counts.
        content.onChange(of: app.purchases.priceLoad.failures) {
            if active, let signal = report.signal(app.purchases.priceLoad, source: source) { Analytics.send(signal) }
        }
    }
}

extension View {
    func trackPricesFailed(_ source: PaywallTrigger, active: Bool = true) -> some View {
        modifier(PricesFailedTracking(source: source, active: active))
    }
}

#if DEBUG
/// The simulator cannot be taken offline: `-devPrices` forces the states.
/// `fail` fails the first two tries (launch and page), `stuck` hangs the first try, `slow` waits
/// 8 s, `nolifetime` leaves the lifetime plan without a price.
enum DevPrices {
    private static var mode: String? { UserDefaults.standard.string(forKey: "devPrices") }

    static func hold(_ attempt: Int) async throws {
        switch mode {
        case "fail" where attempt <= 2:
            try await Task.sleep(for: .seconds(1))
            throw URLError(.notConnectedToInternet)
        case "stuck" where attempt == 1: try await Task.sleep(for: .seconds(600))
        case "slow": try await Task.sleep(for: .seconds(8))
        default: break
        }
    }

    static func filter(_ packages: [Package]) -> [Package] {
        mode == "nolifetime" ? packages.filter { $0.packageType != .lifetime } : packages
    }
}
#endif
