import Foundation
import GRDB
import KelimeCore
import UserNotifications

/// Geliştirici bölümünün işleri (docs/V1_4_PLAN.md §8). Yalnızca Debug ve TestFlight'ta çalışır;
/// hiçbiri TelemetryDeck'e sinyal göndermez.
extension AppModel {
    /// "+1 gün", "+3 gün" (`days`) ya da "Sıfırla" (nil): uygulamanın günü gerçek gün + fark olur.
    /// Tüm tarih hesapları `AppClock.system` üzerinden okur, bu yüzden hepsi birlikte kayar.
    func devSkipDays(_ days: Int?) async {
        guard DevTools.isAvailable else { return }
        DevClock.dayOffset = days.map { DevClock.dayOffset + $0 } ?? 0
        if days == nil { await purchases.devRewindTrial() } else { await purchases.refreshEntitlement() }
        if let database { await WidgetRefresher.refresh(database) }
        dataVersion += 1
        await rescheduleReminder()
        await presentTrialSummaryIfDue()
    }

    /// "Denemeyi şimdi bitir": the trial's end moves to now; the end-of-trial screen follows its
    /// normal rules the next time the app comes to the front.
    func devEndTrialNow() async {
        guard DevTools.isAvailable else { return }
        await purchases.devEndTrialNow()
        dataVersion += 1
    }

    /// Ekranı aç: shows the screen without touching data.
    func devShowTrialSummary() async {
        guard DevTools.isAvailable, router.trialSummary == nil else { return }
        router.trialSummary = await makeTrialSummaryRequest()
    }

    func devShowPaywall(_ trigger: PaywallTrigger) {
        guard DevTools.isAvailable else { return }
        router.devPaywall = AppRouter.PaywallRequest(trigger: trigger, deck: nil)
    }

    func devShowReminderAsk() {
        guard DevTools.isAvailable else { return }
        router.devReminderAsk = true
    }

    /// "Bildirim sorusunu sıfırla": the ask counter and its study-day marks are cleared; the
    /// system permission stays as it is.
    func devResetReminderAsk() {
        guard DevTools.isAvailable else { return }
        ReminderAsk.reset()
    }

    /// "Bildirimi 5 sn sonra gönder": every press sends the next of the four thirsty-plant texts
    /// (`ReminderPlan.thirstyText`), with the real thirsty count (2 when none are thirsty), 5 seconds
    /// from now. Returns a message for the toast.
    func devSendReminderSoon() async -> String {
        guard DevTools.isAvailable else { return "" }
        var allowed = await Reminder.isAuthorized()
        if !allowed { allowed = await Reminder.requestAuthorization() }
        guard allowed else { return "Bildirim izni Ayarlar'dan açılabilir" }
        let clock = clock
        guard let thirsty = await read({ db in
            try Garden.thirstyCounts(db: db, from: clock.today, days: 1)
        }) else { return "Bildirim metni hazırlanamadı" }
        let defaults = UserDefaults.standard
        let step = defaults.integer(forKey: "dev_reminder_step")
        defaults.set(step + 1, forKey: "dev_reminder_step")
        let count = (thirsty.first ?? 0) > 0 ? thirsty[0] : 2
        let item = ReminderPlan.thirstyText(count: count, variant: step)
        let content = UNMutableNotificationContent()
        content.title = item.title
        content.body = item.body
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: "dev-reminder-test", content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false))
        try? await UNUserNotificationCenter.current().add(request)
        return "5 saniye sonra gelecek (\(step % ReminderPlan.thirstyVariants + 1)/4): \(item.body)"
    }

    /// "Yeni kullanıcı gibi davran": the free game rounds apply as on a new install, with today's
    /// rounds unused. The developer's Pro switch goes off, or nothing would show.
    var actsAsNewUser: Bool {
        DevTools.isAvailable && ((try? database?.reader.read { db in try Settings.bool(.gameLimitDev, in: db) }) ?? false)
    }

    func setActsAsNewUser(_ on: Bool) async {
        guard DevTools.isAvailable else { return }
        if on { DevTools.forcePro = false }
        await write(rebuildQueue: false) { db in
            try Settings.set(.gameLimitDev, on ? "1" : nil, in: db)
            try GameQuota.devClearRounds(db: db)
        }
        await purchases.refreshEntitlement()
    }
}
