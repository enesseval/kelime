import Foundation
import KelimeCore

/// The app's side of `ReviewAskRule`: counts and dates in UserDefaults, plus the store links.
enum ReviewAsk {
    private static let countKey = "reviewAsk.count"
    private static let lastKey = "reviewAsk.last"
    private static let tappedKey = "reviewAsk.tapped"
    /// When a paywall or trial summary last showed. It counts as "this session" for 30 minutes;
    /// after a longer gap the session is over and the rating prompt may come again.
    nonisolated(unsafe) static var lastPaywallAt: Date?
    static let sessionGap: TimeInterval = 30 * 60
    static func paywallThisSession(now: Date = AppClock.system.now) -> Bool {
        lastPaywallAt.map { now.timeIntervalSince($0) < sessionGap } ?? false
    }

    static let writeReviewURL = URL(string: "https://apps.apple.com/app/id6823302964?action=write-review")!
    static let storeURL = URL(string: "https://apps.apple.com/tr/app/id6823302964")!
    /// "Arkadaşına öner": the text stays, the link carries the source (`k=profile`).
    static var shareText: String {
        "Kilit ekranında her gün İngilizce kelime öğreniyorum: Kilit Kelime. Ücretsiz indir: \(ShareLinkBuilder.link(source: "profile"))"
    }

    static func shouldAsk(studyDays: Int, accuracy: Double, now: Date = AppClock.system.now) -> Bool {
        let d = UserDefaults.standard
        // A share prompt that day holds back the automatic rating request (docs/V1_4_3_PLAN.md §2.2).
        if ShareMoments.promptedToday(today: LocalDate(now, calendar: .current)) { return false }
        return ReviewAskRule.shouldAsk(
            studyDays: studyDays, accuracy: accuracy, paywallThisSession: paywallThisSession(now: now),
            asks: d.integer(forKey: countKey), lastAsk: d.object(forKey: lastKey) as? Date,
            tappedRateRow: d.bool(forKey: tappedKey), now: now)
    }

    static func noteAsked(now: Date = AppClock.system.now) {
        let d = UserDefaults.standard
        d.set(d.integer(forKey: countKey) + 1, forKey: countKey)
        d.set(now, forKey: lastKey)
    }

    static func noteRateRowTapped() { UserDefaults.standard.set(true, forKey: tappedKey) }
}
