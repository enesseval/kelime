import Foundation
import KelimeCore
import RevenueCat
import UserNotifications

/// The year-end campaign's app side (docs/V1_4_3_PLAN.md §7): banner state in UserDefaults, the
/// 6 January reminder, and the signals. The rules live in `NewYearCampaign`.
enum CampaignStore {
    private static let dismissedKey = "campaign.newyear.dismissedOn"
    static let reminderID = "campaign-newyear-reminder"
    static let lifetimeKey = "campaign.lifetimeOwner"

    static func bannerState(_ defaults: UserDefaults = .standard) -> NewYearCampaign.BannerState {
        NewYearCampaign.BannerState(dismissedOn: (defaults.string(forKey: dismissedKey)).flatMap(LocalDate.init(string:)))
    }

    static func dismiss(today: LocalDate, _ defaults: UserDefaults = .standard) {
        defaults.set(today.string, forKey: dismissedKey)
    }

    static var isLifetimeOwner: Bool {
        get { UserDefaults.standard.bool(forKey: lifetimeKey) }
        set { UserDefaults.standard.set(newValue, forKey: lifetimeKey) }
    }

    static let startID = "campaign-newyear-start"
    static let startPlannedKey = "campaign.startPlanned"
    static let enabledKey = "campaign.notifications"

    /// "Kampanya bildirimleri" in Profil; on by default.
    static var notificationsEnabled: Bool {
        get { UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: enabledKey) }
    }

    static func kind(of identifier: String) -> String? {
        identifier == startID ? "start" : identifier == reminderID ? "lastday" : nil
    }

    static func cancelAll() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [startID, reminderID])
    }

    /// The paywall was opened: the start notification is no longer needed.
    static func paywallOpened() {
        Task {
            let center = UNUserNotificationCenter.current()
            guard await center.pendingNotificationRequests().contains(where: { $0.identifier == startID }) else { return }
            center.removePendingNotificationRequests(withIdentifiers: [startID])
        }
    }

    /// Plans the start and last-day notifications (§7.5), or removes them when the campaign is off
    /// or ended, the learner owns lifetime Pro, the setting is off or notifications are not
    /// allowed. Safe to call often: the start one is planned once.
    static func syncNotifications(campaign: NewYearCampaign?, lifetimePrice: String?, discounted: Bool, isLifetime: Bool, now: Date = AppClock.system.now) async {
        guard let campaign else { cancelAll(); return }
        // The store price is not loaded yet: change nothing now, the next foreground plans it.
        guard let price = lifetimePrice else { return }
        let defaults = UserDefaults.standard
        let allowed = await Reminder.isAuthorized()
        let planned = defaults.bool(forKey: startPlannedKey)
        let items = campaign.notifications(price: price, isLifetime: isLifetime, allowed: allowed, enabled: notificationsEnabled,
                                           startAlreadyPlanned: planned, discounted: discounted, now: now, calendar: .current)
        let center = UNUserNotificationCenter.current()
        if !items.contains(where: { $0.kind == .lastday }) { center.removePendingNotificationRequests(withIdentifiers: [reminderID]) }
        if isLifetime || !allowed || !notificationsEnabled { center.removePendingNotificationRequests(withIdentifiers: [startID]) }
        let pending = Set(await center.pendingNotificationRequests().map(\.identifier))
        for item in items {
            let id = item.kind == .start ? startID : reminderID
            if item.kind == .lastday, pending.contains(id) { continue }
            let content = UNMutableNotificationContent()
            content.title = LearnedWording.apply(item.title)
            content.body = item.body
            content.sound = .default
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: item.date)
            try? await center.add(UNNotificationRequest(identifier: id, content: content,
                                                        trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
            if item.kind == .start { defaults.set(true, forKey: startPlannedKey) }
            Analytics.signal("campaign.notification.scheduled", ["kind": item.kind.rawValue])
        }
    }
}
