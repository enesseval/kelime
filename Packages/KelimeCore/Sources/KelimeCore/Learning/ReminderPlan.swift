import Foundation

/// The daily reminder's texts for the coming days (docs/V1_1_PLAN.md §1).
///
/// iOS can't run code when a local notification fires, so the app schedules one notification per
/// day ahead and rebuilds the plan whenever the streak can change (app opened, a day studied,
/// reminder time changed). Each planned day assumes nothing is studied between now and then;
/// studying reschedules, which drops that day's reminder.
public enum ReminderPlan {
    /// Days scheduled ahead. A learner away longer than this gets no more reminders until the
    /// app is opened again.
    public static let daysAhead = 14

    public struct Item: Equatable, Sendable {
        /// Days from today (0 = today).
        public var offset: Int
        public var title: String
        public var body: String
    }

    public static let regularTitle = "Tekrar zamanı"
    public static let regularBody = "Günde bir hatırlatma: 2 dakikalık bir Hızlı Tekrar seni bekliyor."
    public static let riskTitle = "Serin bu akşam bitiyor"
    public static func riskBody(_ days: Int) -> String { "\(days) günlük serin bu akşam bitiyor. 2 dakikalık bir tur yeter." }

    /// - Parameters:
    ///   - streak: the streak as of now.
    ///   - todayStillAhead: today's reminder time hasn't passed yet.
    ///   - thirsty: thirsty plants on each day ahead (index 0 = today), see `Garden`; a regular
    ///     reminder uses one of the four `thirstyText` variants when N > 0.
    ///   - today: the local day of offset 0; the variant of a day is its `dayIndex` mod 4.
    public static func items(streak: StreakStatus, todayStillAhead: Bool, thirsty: [Int] = [], today: LocalDate, daysAhead: Int = daysAhead) -> [Item] {
        var items: [Item] = []
        for offset in 0..<daysAhead {
            if offset == 0 {
                // Studied today: no reminder today.
                guard todayStillAhead, !streak.studiedToday else { continue }
                items.append(streak.atRisk ? risk(0, streak.current) : regular(0, thirsty, today))
            } else if offset == 1, streak.studiedToday, streak.current > 0 {
                // Studied today and nothing tomorrow yet: tomorrow evening the streak is at risk.
                items.append(risk(1, streak.current))
            } else {
                items.append(regular(offset, thirsty, today))
            }
        }
        return items
    }

    public static let thirstyVariants = 4

    /// The thirsty-plant text for `count` plants (docs/V1_4_PLAN.md §9.6); `variant` is taken mod 4.
    public static func thirstyText(count: Int, variant: Int) -> (title: String, body: String) {
        let one = count == 1
        switch ((variant % 4) + 4) % 4 {
        case 0:
            return ("Bahçen susadı 💧", one
                ? "1 bitkin boynunu büktü. 2 dakikalık bir tur onu canlandırır."
                : "\(count) bitkin boynunu büktü. 2 dakikalık bir tur hepsini canlandırır.")
        case 1:
            return (one ? "1 bitki seni bekliyor 🌱" : "\(count) bitki seni bekliyor 🌱", one
                ? "Kelimen solmadan bir uğra, küçük bir tekrar yeter."
                : "Kelimelerin solmadan bir uğra, küçük bir tekrar yeter.")
        case 2:
            return ("Bugün sulama günü 🪴", one
                ? "1 kelimen unutulmak üzere. Sula, yeniden yeşersin."
                : "\(count) kelimen unutulmak üzere. Sula, yeniden yeşersinler.")
        default:
            return ("Bahçıvan aranıyor 👀", one
                ? "1 susamış bitki var ve gözü sende."
                : "\(count) susamış bitki var ve hepsinin gözü sende.")
        }
    }

    private static func regular(_ offset: Int, _ thirsty: [Int], _ today: LocalDate) -> Item {
        let count = thirsty.indices.contains(offset) ? thirsty[offset] : 0
        guard count > 0 else { return Item(offset: offset, title: regularTitle, body: regularBody) }
        let text = thirstyText(count: count, variant: today.adding(days: offset).dayIndex)
        return Item(offset: offset, title: text.title, body: text.body)
    }
    private static func risk(_ offset: Int, _ days: Int) -> Item { Item(offset: offset, title: riskTitle, body: riskBody(days)) }
}
