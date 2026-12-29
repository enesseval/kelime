import Foundation

/// The in-app year-end campaign (docs/V1_4_3_PLAN.md §7). It is switched on only by the
/// RevenueCat offering metadata; without it, or once `ends` has passed, nothing shows.
public struct NewYearCampaign: Equatable, Sendable {
    public var ends: Date
    /// The last campaign day, as written in `ends` (its own offset).
    public var endsDay: LocalDate
    /// Old lifetime price text, e.g. "699,99 TL".
    public var lifetimeWas: String
    /// Normal yearly price text after the first year, e.g. "249,99 TL".
    public var yearlyAfter: String?

    public static let paywallSource = "newyear"
    public static let stripText = "Yılbaşına özel"
    public static let bannerTitle = "Yılbaşına özel"
    public static let bannerButton = "İncele"

    /// `metadata` of the `default` offering: `{"campaign":"newyear","ends":"2027-01-07T23:59:00+03:00",
    /// "lifetime_was":"699,99 TL","yearly_after":"249,99 TL"}`.
    public static func parse(_ metadata: [String: Any]?, now: Date) -> NewYearCampaign? {
        guard let metadata, metadata["campaign"] as? String == "newyear",
              let raw = metadata["ends"] as? String, let was = metadata["lifetime_was"] as? String, !was.isEmpty,
              let ends = parseDate(raw), now < ends,
              let endsDay = LocalDate(string: String(raw.prefix(10))) else { return nil }
        let after = (metadata["yearly_after"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        return NewYearCampaign(ends: ends, endsDay: endsDay, lifetimeWas: was, yearlyAfter: after)
    }

    static func parseDate(_ raw: String) -> Date? {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        if let d = f.date(from: raw) { return d }
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f.date(from: raw)
    }

    private static let months = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]

    /// "7 Ocak".
    public var endsText: String { "\(endsDay.day) \(Self.months[endsDay.month - 1])" }

    /// "Yılbaşına özel · 7 Ocak'a kadar" (paywall strip).
    public var paywallStrip: String { "\(Self.stripText) · \(endsText)'a kadar" }

    /// The last campaign day.
    public func isLastDay(_ today: LocalDate) -> Bool { today == endsDay }

    // MARK: Bugün card (docs/SYNC.md, 1.4.4 ekleri)

    public static let bannerProduct = "Ömür boyu Pro"
    public static let oldPriceSpoken = "eski fiyat"

    /// "Son 14 gün" (both today and the last day count), "Bugün son gün" on the last day.
    public func daysLeftLabel(today: LocalDate) -> String {
        isLastDay(today) ? "Bugün son gün" : "Son \(endsDay.days(since: today) + 1) gün"
    }

    /// "7 Ocak'a kadar".
    public var untilLine: String { "\(endsText)'a kadar" }

    /// The struck-through price; none when there is no discount or it is in another currency.
    public func oldPriceText(discounted: Bool) -> String? { discounted ? lifetimeWas : nil }

    /// The discount of a store price: only a Turkish lira price can be compared with `lifetime_was`.
    public func discountLabel(price: Decimal, currency: String?) -> String? {
        currency == "TRY" ? discountLabel(price: price) : nil
    }

    /// "%33 indirim": from the store price and the old price, rounded down. Nil when either cannot be read.
    public func discountLabel(price: Decimal) -> String? {
        guard let was = Self.amount(lifetimeWas), was > 0, price < was else { return nil }
        let percent = NSDecimalNumber(decimal: (1 - price / was) * 100).doubleValue
        let whole = Int(percent.rounded(.down) + 1e-9)
        guard whole >= 1 else { return nil }   // under one percent is no discount to announce
        return "%\(whole) indirim"
    }

    /// "399,99 TL": the way the metadata writes prices (not the store's "₺399,99").
    public static func tl(_ price: Decimal) -> String {
        let cents = NSDecimalNumber(decimal: price * 100).rounding(accordingToBehavior: nil).intValue
        let whole = String(cents / 100)
        var grouped = ""
        for (i, ch) in whole.reversed().enumerated() {
            if i > 0, i % 3 == 0 { grouped.append(".") }
            grouped.append(ch)
        }
        let cents2 = String(format: "%02d", cents % 100)
        return String(grouped.reversed()) + "," + cents2 + " TL"
    }

    /// The number in a price text such as "699,99 TL" or "1.299,99 TL".
    public static func amount(_ text: String) -> Decimal? {
        var s = text.filter { $0.isNumber || $0 == "," || $0 == "." }
        if s.contains(",") { s = s.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".") }
        return Decimal(string: s, locale: Locale(identifier: "en_US_POSIX"))
    }

    /// The small line of the "Kar yağdı" screen.
    public func welcomeLine(price: String, discounted: Bool) -> String {
        discounted ? "Yılbaşı hediyesi: ömür boyu Pro \(lifetimeWas) yerine \(price)" : "Yılbaşına özel: ömür boyu Pro \(price)"
    }
    public static let welcomeLink = "İncele ›"

    // MARK: Banner visibility

    /// Persisted state of the Bugün banner.
    public struct BannerState: Codable, Equatable, Sendable {
        public var dismissedOn: LocalDate?
        public init(dismissedOn: LocalDate? = nil) { self.dismissedOn = dismissedOn }
    }

    /// After × the banner is hidden that day and the 3 days after; it returns on day 4.
    public static let hiddenDays = 4

    /// Who sees it (§7.3): not a lifetime owner; after × hidden for the day and the next 3, and from the day
    /// before the last day on once more if it was closed earlier.
    public func bannerVisible(isLifetime: Bool, state: BannerState, today: LocalDate) -> Bool {
        guard !isLifetime, today <= endsDay else { return false }
        guard let dismissed = state.dismissedOn else { return true }
        let lastTwo = endsDay.adding(days: -1)
        if today >= lastTwo { return dismissed < lastTwo }
        return today.days(since: dismissed) >= Self.hiddenDays
    }

    // MARK: Notifications (§7.5)

    public enum NotificationKind: String, Sendable { case start, lastday }

    public struct PlannedNotification: Equatable, Sendable {
        public var kind: NotificationKind
        public var date: Date
        public var title: String
        public var body: String
    }

    public static let startTitle = "Yeni yıla İngilizceyle girelim mi?"
    public static let lastDayTitle = "Yarın son gün"
    public func startBody(price: String, discounted: Bool = true) -> String {
        discounted ? "Yılbaşına özel ömür boyu Pro \(lifetimeWas) yerine \(price). Teklif \(endsText)'ta bitiyor."
            : "Yılbaşına özel ömür boyu Pro \(price). Teklif \(endsText)'ta bitiyor."
    }
    public static func lastDayBody(price: String) -> String { "Ömür boyu Pro'da yılbaşı fiyatı yarın bitiyor: \(price)." }

    /// Start notification time: three hours after the first launch; inside 21:00-09:00 it waits for
    /// the next 12:00.
    public static func startDate(launch: Date, calendar: Calendar) -> Date {
        let plain = launch.addingTimeInterval(3 * 3600)
        let hour = calendar.component(.hour, from: plain)
        guard hour >= 21 || hour < 9 else { return plain }
        let base = hour >= 21 ? (calendar.date(byAdding: .day, value: 1, to: plain) ?? plain) : plain
        return calendar.date(bySettingHour: 12, minute: 0, second: 0, of: base) ?? plain
    }

    /// The last-day reminder: the day before the last day at 12:00.
    public func lastDayDate(calendar: Calendar) -> Date? {
        let day = endsDay.adding(days: -1)
        return calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 12))
    }

    /// The notifications to have pending now: at most two, only for learners without a lifetime
    /// Pro who allowed notifications and keep the setting on. The start one is planned once
    /// (`startAlreadyPlanned`), and not at all when it would land on the last-day reminder's day.
    public func notifications(price: String, isLifetime: Bool, allowed: Bool, enabled: Bool,
                              startAlreadyPlanned: Bool, discounted: Bool = true, now: Date, calendar: Calendar) -> [PlannedNotification] {
        guard !isLifetime, allowed, enabled, now < ends else { return [] }
        var items: [PlannedNotification] = []
        let last = lastDayDate(calendar: calendar)
        if let last, last > now {
            items.append(PlannedNotification(kind: .lastday, date: last, title: Self.lastDayTitle, body: Self.lastDayBody(price: price)))
        }
        if !startAlreadyPlanned {
            let start = Self.startDate(launch: now, calendar: calendar)
            let sameDayAsLast = last.map { calendar.isDate(start, inSameDayAs: $0) } ?? false
            if start < ends, !sameDayAsLast, last.map({ start < $0 }) ?? true {
                items.append(PlannedNotification(kind: .start, date: start, title: Self.startTitle, body: startBody(price: price, discounted: discounted)))
            }
        }
        return items.sorted { $0.date < $1.date }
    }
}

/// How the yearly plan's store intro offer reads (§7.2).
public enum YearlyIntroKind: Equatable, Sendable {
    /// A free trial: the existing texts.
    case trial
    /// The first year at a lower price, paid up front.
    case paidFirstYear(price: String, normal: String)
    /// No offer (not eligible or none): the normal price texts.
    case none
}

extension YearlyIntroKind {
    /// What the store's offer on the yearly plan is. Without one (or before the prices load) no
    /// screen speaks of free days.
    public static func from(eligible: Bool, freeTrial: Bool, paidUpFront: (price: String, normal: String)?) -> YearlyIntroKind {
        guard eligible else { return .none }
        if let paidUpFront { return .paidFirstYear(price: paidUpFront.price, normal: paidUpFront.normal) }
        return freeTrial ? .trial : .none
    }
}

public enum YearlyPlanTexts {
    public static func note(_ kind: YearlyIntroKind) -> String? {
        if case .paidFirstYear(let price, let normal) = kind { return "İlk yıl \(price), sonra yılda \(normal)" }
        return nil
    }

    public static func button(_ kind: YearlyIntroKind) -> String? {
        if case .paidFirstYear = kind { return "Yıllık Pro'yu al" }
        return nil
    }

    public static func legal(_ kind: YearlyIntroKind) -> String? {
        if case .paidFirstYear(let price, let normal) = kind {
            return "İlk yıl \(price) tek seferde alınır; sonra her yıl \(normal) olarak yenilenir. İstediğin zaman iptal edebilirsin."
        }
        return nil
    }
}
