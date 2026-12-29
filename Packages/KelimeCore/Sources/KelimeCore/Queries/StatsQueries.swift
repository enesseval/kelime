import Foundation
import GRDB

/// Gentle weekly tracking for Bugün and Kelimelerim. Missing a day shows nothing negative.
public struct WeekStats: Sendable, Equatable {
    /// Cards that became (or were confirmed) learned this week.
    public var learnedThisWeek: Int
    /// Cards currently struggling.
    public var strugglingNow: Int
    /// Monday…Sunday of the current week, with whether any answer was logged that day.
    public var days: [Day]
    /// Days in a row with an answer, up to today (or yesterday, while today is still open).
    public var streak: Int = 0

    public struct Day: Sendable, Equatable {
        public var date: LocalDate
        public var reviewed: Bool
        /// Turkish one-letter weekday: P S Ç P C C P.
        public var initial: String
    }
}

public enum StatsQueries {
    static let weekdayInitials = ["P", "S", "Ç", "P", "C", "C", "P"] // Pazartesi … Pazar

    /// Monday of the week containing `day`.
    public static func weekStart(for day: LocalDate) -> LocalDate {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let date = utc.date(from: DateComponents(year: day.year, month: day.month, day: day.day))!
        let weekday = utc.component(.weekday, from: date) // 1 = Sunday
        let offset = (weekday + 5) % 7 // days since Monday
        return day.adding(days: -offset)
    }

    public static func week(db: Database, clock: AppClock) throws -> WeekStats {
        let today = clock.today
        let start = weekStart(for: today)
        let end = start.adding(days: 6)
        let codes = try LearningLanguage.current(db: db).codes
        let learned = try Int.fetchOne(db, SQLRequest<Int>("""
            SELECT COUNT(*) FROM card_state WHERE state = \(LearningState.learned) AND last_answered_on BETWEEN \(start) AND \(end)
              AND card_id NOT IN (SELECT id FROM card WHERE lang NOT IN \(codes))
            """)) ?? 0
        let struggling = try Mistakes.count(db: db)
        // The same days the streak counts: a finished round, a solved crossword word or a game.
        let reviewedDays = try Set(LocalDate.fetchAll(db, sql: """
            SELECT day FROM streak_day WHERE day BETWEEN ? AND ?
            """, arguments: [start, end]))
        let days = (0..<7).map { i -> WeekStats.Day in
            let d = start.adding(days: i)
            return WeekStats.Day(date: d, reviewed: reviewedDays.contains(d), initial: weekdayInitials[i])
        }
        return WeekStats(learnedThisWeek: learned, strugglingNow: struggling, days: days, streak: try streak(db: db, clock: clock))
    }

    /// The study streak (see `Streak`).
    public static func streak(db: Database, clock: AppClock) throws -> Int {
        try Streak.status(db: db, clock: clock).current
    }

    /// Days from today until `examDate`; nil when there is no date or it has passed.
    public static func daysUntilExam(_ examDate: LocalDate?, clock: AppClock) -> Int? {
        guard let examDate else { return nil }
        let days = examDate.days(since: clock.today)
        return days >= 0 ? days : nil
    }
}
