import Foundation
import KelimeCore
import MetricKit
import UserNotifications

/// The last screen the learner saw, kept on the device so a crash report can say where it
/// happened (`app.crashed` → `screen`). Names only, never content.
enum ScreenLog {
    private static let key = "screen.last"

    static var last: String { UserDefaults.standard.string(forKey: key) ?? "launch" }

    static func note(_ name: String) {
        guard name != last else { return }
        UserDefaults.standard.set(name, forKey: key)
    }
}

/// Crash reports through MetricKit: iOS hands over crash diagnostics on the next launch after
/// a crash, and each one goes out once as `app.crashed` with the fields of docs/V1_4_PLAN.md §1
/// (version, build, exception, first frame in our own code, last screen). No personal data.
final class CrashReporter: NSObject, MXMetricManagerSubscriber, @unchecked Sendable {
    static let shared = CrashReporter()

    func start() {
        MXMetricManager.shared.add(self)
    }

    func didReceive(_ payloads: [MXDiagnosticPayload]) {
        let appBinary = Bundle.main.object(forInfoDictionaryKey: "CFBundleExecutable") as? String ?? "Kelime"
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        for payload in payloads {
            for crash in payload.crashDiagnostics ?? [] {
                let build = crash.metaData.applicationBuildVersion
                let frame = CrashReport.firstAppFrame(treeJSON: crash.callStackTree.jsonRepresentation(), appBinary: appBinary)
                let exception = CrashReport.exceptionName(type: crash.exceptionType?.intValue, signal: crash.signal?.intValue)
                Analytics.send(.appCrashed(version: version, build: build, exception: exception, frame: frame, screen: ScreenLog.last))
            }
        }
    }
}

/// `reminder.permission`: where the notification permission stands, at most once a day.
enum ReminderPermissionSignal {
    private static let key = "reminder.permission.day"

    static func sendOncePerDay(today: LocalDate) async {
        guard UserDefaults.standard.string(forKey: key) != today.string else { return }
        UserDefaults.standard.set(today.string, forKey: key)
        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        let state: String = switch status {
        case .authorized, .provisional, .ephemeral: "granted"
        case .denied: "denied"
        default: "notAsked"
        }
        Analytics.send(.reminderPermission(state))
    }
}
