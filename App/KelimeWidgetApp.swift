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
                .task {
                    await model.start()
                    // A reminder tap opens a Quick Review once the app is ready.
                    appDelegate.onCampaignTap = { [model] kind in
                        Analytics.signal("campaign.notification.opened", ["kind": kind])
                        model.router.showPaywall(.newyear)
                    }
                    appDelegate.onReminderTap = { [model] in
                        model.openedByLink = true
                        Task { await model.startQuickReview() }
                    }
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { Task { await model.becameActive() } }
                }
        }
    }
}
