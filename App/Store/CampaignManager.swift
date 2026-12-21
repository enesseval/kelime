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

    /// Plans the 6 January 12:00 reminder, or removes it when the campaign is off, ended, the learner
    /// has Pro, or notifications are not allowed. Safe to call often: it replaces the same request.
    static func syncReminder(campaign: NewYearCampaign?, lifetimePrice: String?, isPro: Bool, now: Date = AppClock.system.now) async {
        let center = UNUserNotificationCenter.current()
        guard let campaign, let price = lifetimePrice else {
            center.removePendingNotificationRequests(withIdentifiers: [reminderID])
            return
        }
        let allowed = await Reminder.isAuthorized()
        guard let date = campaign.reminderDate(isPro: isPro, notificationsAllowed: allowed, now: now, calendar: .current) else {
            center.removePendingNotificationRequests(withIdentifiers: [reminderID])
            return
        }
        let content = UNMutableNotificationContent()
        content.body = campaign.reminderText(price: price)
        content.sound = .default
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        try? await center.add(UNNotificationRequest(identifier: reminderID, content: content,
                                                    trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
    }
}
