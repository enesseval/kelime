import SwiftUI
import TipKit

@main
struct KelimeWidgetApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        try? Tips.configure()
        Analytics.start()
        CrashReporter.shared.start()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .background {
                    AppearanceControl(forceDark: model.forcesDark) { dark in
                        if model.systemDark != dark { model.systemDark = dark }
                    }
                }
                .task {
                    model.hasPendingTap = { [appDelegate] in appDelegate.hasPendingTap }
                    await model.start()
                    try? await Task.sleep(for: .seconds(2))
                    await model.devOpenRequestedScreen()
                    // `-autotest 1` (Debug or TestFlight developer builds): runs the self test with no taps
                    // and writes Documents/autotest-latest.log (docs/V1_4_3_TEST.md).
                    if let code = InviteClaimProbe.requestedCode {
                        try? await Task.sleep(for: .seconds(6))
                        await InviteClaimProbe.run(code: code, model: model)
                    }
                    if AutoTestRunner.launchRequested {
                        try? await Task.sleep(for: .seconds(6))   // lets RevenueCat and the store load
                        let runner = AutoTestRunner(purchases: model.purchases)
                        await runner.run()
                    }
                    // A reminder tap opens a Quick Review once the app is ready.
                    appDelegate.onCampaignTap = { [model] kind in
                        Analytics.signal("campaign.notification.opened", ["kind": kind])
                        model.router.showPaywall(.newyear)
                    }
                    appDelegate.onReminderTap = { [model] in
                        model.openedByLink = true
                        Task { await model.startQuickReview() }
                    }
                    model.tapsRouted = true
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        // On its own: `becameActive` waits for the network first.
                        Task { await model.refreshWidgetState() }
                        Task { await model.becameActive() }
                    }
                }
        }
    }
}
