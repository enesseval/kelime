import Foundation
import GRDB

/// The YDS Hazırlık Planı (docs/V1_4_3_PLAN.md §8): a one-time product for learners who prepare
/// only for YDS. It opens four things, nothing else: the YDS daily plan line, the YDS lock-screen
/// countdown, unlimited Yanlışlarım and the weekly mini exam. It ends with the exam day.
public enum YDSPlan {
    public static let productID = "yds.plan.2027a"
    public static let entitlementID = "yds_plan"
    public static let offeringID = "ydsplan"
    /// 28 March 2027 23:59, Europe/Istanbul. Offering metadata `ends` may move it.
    public static let defaultEnds = try! Date("2027-03-28T23:59:00+03:00", strategy: .iso8601)
    public static let examDay = ExamGoal.ydsDate

    /// `ends` from the offering metadata, when it is a readable date.
    public static func ends(fromMetadata metadata: [String: Any]?) -> Date? {
        guard let raw = metadata?["ends"] as? String else { return nil }
        return NewYearCampaign.parseDate(raw)
    }

    /// The plan is on: the entitlement is active and the end has not passed.
    public static func isActive(entitled: Bool, now: Date, ends: Date = defaultEnds) -> Bool {
        entitled && now < ends
    }

    public static func isActive(db: Database, now: Date = AppClock.system.now) throws -> Bool {
        guard try Settings.bool(.ydsPlan, in: db) else { return false }
        let ends = try Settings.int(.ydsPlanEnds, in: db).map { Date(timeIntervalSince1970: TimeInterval($0)) } ?? defaultEnds
        return now < ends
    }

    /// Whether the exam plan line and the lock-screen countdown are open for `exam`.
    public static func unlocksExamPlan(isPro: Bool, planActive: Bool, exam: DeckID?) -> Bool {
        isPro || (planActive && exam == .yds)
    }

    /// Unlimited Yanlışlarım (§6.4).
    public static func unlocksMistakes(isPro: Bool, planActive: Bool) -> Bool { isPro || planActive }

    /// Whether the plan is offered (every entry point): the goal is YDS, no Pro, not owned, not over.
    public static func offerVisible(isPro: Bool, owned: Bool, goal: DeckID?, now: Date, ends: Date = defaultEnds) -> Bool {
        !isPro && !owned && goal == .yds && now < ends
    }

    /// Days to the exam; nil once it is over.
    public static func daysLeft(today: LocalDate) -> Int? {
        let days = examDay.days(since: today)
        return days >= 0 ? days : nil
    }

    /// What buying does to the goal: YDS with the exam date.
    public static var purchaseGoal: GoalChoice { .exam(.yds, date: examDay) }

    /// "149 TL" (whole amounts without decimals).
    public static func priceText(_ price: Decimal) -> String {
        let cents = NSDecimalNumber(decimal: price * 100).rounding(accordingToBehavior: nil).intValue
        return cents % 100 == 0 ? "\(cents / 100) TL" : NewYearCampaign.tl(price)
    }

    /// "149,99 TL" for a Turkish lira price, else the store's own text ("$4.99").
    public static func priceText(_ price: Decimal, currency: String?, storeText: String) -> String {
        currency == "TRY" ? priceText(price) : storeText
    }

    // MARK: After the exam (§8.5)

    /// The one-time card after the exam: the plan was bought, no Pro, the exam is over, not shown yet.
    public static func afterExamCardDue(owned: Bool, isPro: Bool, now: Date, shown: Bool, ends: Date = defaultEnds) -> Bool {
        owned && !isPro && now >= ends && !shown
    }

    /// Words learned in the YDS list.
    public static func learnedCount(db: Database) throws -> Int {
        guard let filter = CardQueries.deckFilter([.yds]) else { return 0 }
        return try Int.fetchOne(db, SQLRequest<Int>("""
            SELECT COUNT(*) FROM card c JOIN card_state s ON s.card_id = c.id WHERE \(filter) AND s.state = 'learned'
            """)) ?? 0
    }

    // MARK: Texts

    public static let title = "YDS'ye kadar senin planın"
    /// The big serif line of the half sheet (cihaz testi sonrası, 22.12): "YDS'ye 97 gün".
    public static func headline(daysLeft: Int) -> String { daysLeft == 0 ? "YDS bugün" : "YDS'ye \(daysLeft) gün" }
    public static let kicker = "YDS HAZIRLIK PLANI"
    /// One symbol per bullet, in the order of `bullets`.
    public static let bulletSymbols = ["calendar.badge.clock", "lock.iphone", "checklist", "arrow.counterclockwise"]
    public static func subtitle(daysLeft: Int) -> String {
        daysLeft == 0 ? "Sınav bugün." : "Sınava \(daysLeft) gün var. Her gün ne çalışacağını senin için ayarlayalım."
    }
    public static let bullets = [
        "Sınav tarihine göre günlük kelime planı",
        "Kilit ekranında YDS geri sayımı",
        "Her hafta 20 soruluk mini deneme",
        "Zorlandığın kelimelerin hepsini tekrar",
    ]
    public static func priceLine(_ price: String) -> String { "\(price) · tek seferlik · 28 Mart 2027'ye kadar" }
    public static let buyButton = "Planımı başlat"
    public static let proLink = "Tüm Pro özelliklerini gör"
    public static let legal = "Tek seferlik ödemedir, abonelik değildir. Plan 28 Mart 2027 YDS gününde sona erer."
    public static let purchasedToast = "Planın hazır! YDS'ye kadar seninleyiz."
    public static let lockedLine = "Günlük plan ve mini deneme"
    public static func paywallLink(price: String) -> String { "Yalnız YDS'ye mi hazırlanıyorsun? YDS planına bak · \(price)" }
    public static let settingsRow = "YDS Hazırlık Planı · 28 Mart 2027'ye kadar"
    public static let afterExamTitle = "Emeğine sağlık!"
    public static func afterExamText(learned: Int) -> String {
        "YDS bitti; öğrendiğin \(learned) kelime seninle. Kilit ekranında her gün İngilizce için Pro'ya göz at."
    }
    public static let afterExamButton = "Pro'ya bak"
}
