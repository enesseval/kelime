import Foundation

/// The in-app year-end campaign (docs/V1_4_3_PLAN.md §7). It is switched on only by the
/// RevenueCat offering metadata; without it, or once `ends` has passed, nothing shows.
public struct NewYearCampaign: Equatable, Sendable {
    public var ends: Date
    /// The last campaign day, as written in `ends` (its own offset).
    public var endsDay: LocalDate
    /// Old lifetime price text, e.g. "599,99 TL".
    public var lifetimeWas: String
    /// Normal yearly price text after the first year, e.g. "249,99 TL".
    public var yearlyAfter: String?

    public static let paywallSource = "newyear"
    public static let stripText = "Yılbaşına özel"
    public static let bannerTitle = "Yılbaşına özel"
    public static let bannerButton = "İncele"

    /// `metadata` of the `default` offering: `{"campaign":"newyear","ends":"2027-01-07T23:59:00+03:00",
    /// "lifetime_was":"599,99 TL","yearly_after":"249,99 TL"}`.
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

    /// The last day: show the "bugün son gün" line.
    public func isLastDay(_ today: LocalDate) -> Bool { today == endsDay }

    /// The Bugün line (§7.3).
    public func bannerLine(price: String, today: LocalDate) -> String {
        isLastDay(today) ? "Ömür boyu Pro \(price) · bugün son gün"
            : "Ömür boyu Pro \(price) (\(lifetimeWas) yerine) · \(endsText)'a kadar"
    }

    /// The reminder text (§7.5).
    public func reminderText(price: String) -> String { "Yılbaşı fırsatı yarın bitiyor: Ömür boyu Pro \(price)." }

    /// "%33 indirim": from the store price and the old price, rounded down. Nil when either cannot be read.
    public func discountLabel(price: Decimal) -> String? {
        guard let was = Self.amount(lifetimeWas), was > 0, price < was else { return nil }
        let percent = NSDecimalNumber(decimal: (1 - price / was) * 100).doubleValue
        return "%\(Int(percent.rounded(.down) + 1e-9))"
            .appending(" indirim")
    }

    /// The number in a price text such as "599,99 TL" or "1.299,99 TL".
    static func amount(_ text: String) -> Decimal? {
        var s = text.filter { $0.isNumber || $0 == "," || $0 == "." }
        if s.contains(",") { s = s.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".") }
        return Decimal(string: s, locale: Locale(identifier: "en_US_POSIX"))
    }

    // MARK: Banner visibility

    /// Persisted state of the Bugün banner.
    public struct BannerState: Codable, Equatable, Sendable {
        public var dismissedOn: LocalDate?
        public init(dismissedOn: LocalDate? = nil) { self.dismissedOn = dismissedOn }
    }

    public static let hiddenDays = 3

    /// Who sees it (§7.3): not a lifetime owner; after × hidden for 3 days, and from the day
    /// before the last day on once more if it was closed earlier.
    public func bannerVisible(isLifetime: Bool, state: BannerState, today: LocalDate) -> Bool {
        guard !isLifetime, today <= endsDay else { return false }
        guard let dismissed = state.dismissedOn else { return true }
        let lastTwo = endsDay.adding(days: -1)
        if today >= lastTwo { return dismissed < lastTwo }
        return today.days(since: dismissed) >= Self.hiddenDays
    }

    // MARK: Reminder

    /// When the local notification fires: the day before the last day at 12:00, only for learners
    /// without Pro who allowed notifications, and only while it is still ahead.
    public func reminderDate(isPro: Bool, notificationsAllowed: Bool, now: Date, calendar: Calendar) -> Date? {
        guard !isPro, notificationsAllowed else { return nil }
        let day = endsDay.adding(days: -1)
        guard let date = calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 12)),
              date > now, now < ends else { return nil }
        return date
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
