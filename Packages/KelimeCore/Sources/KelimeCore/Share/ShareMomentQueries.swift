import Foundation
import GRDB

/// The numbers the share moments read from the database.
public enum ShareMomentQueries {
    public static func totalLearned(db: Database) throws -> Int {
        let code = try LearningLanguage.current(db: db).countCode
        return try Int.fetchOne(db, sql: """
            SELECT COUNT(*) FROM card_state WHERE state = 'learned' AND card_id NOT IN (SELECT id FROM card WHERE lang <> ?)
            """, arguments: [code]) ?? 0
    }

    /// The exam list of the goal (YDS when the YDS list is on and no goal was picked) and the
    /// words learned in it; nil for "Günlük İngilizce".
    public static func exam(db: Database, clock: AppClock = .system) throws -> (name: String, learned: Int)? {
        var deck = try ExamGoal.current(db: db, clock: clock)?.exam
        if deck == nil, try Preferences.load(db).enabledDecks.contains(.yds) { deck = .yds }
        guard let deck, let filter = CardQueries.deckFilter([deck]) else { return nil }
        let learned = try Int.fetchOne(db, SQLRequest<Int>("""
            SELECT COUNT(*) FROM card c JOIN card_state s ON s.card_id = c.id
            WHERE \(filter) AND s.state = 'learned'
            """)) ?? 0
        return (deck.rawValue, learned)
    }

    /// Own lists (not imported) whose words are all learned, with at least `minWords` words.
    public static func finishedOwnLists(db: Database) throws -> [(id: String, name: String, total: Int, learned: Int)] {
        try UserLists.summaries(db: db)
            .filter { !$0.list.imported && $0.total >= ShareMomentPolicy.minListWords && $0.learned >= $0.total }
            .map { ($0.list.id, $0.list.title, $0.total, $0.learned) }
    }

    /// Study days in the week that starts on `weekStart`.
    public static func studyDays(weekStart: LocalDate, db: Database) throws -> Int {
        try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM streak_day WHERE day BETWEEN ? AND ?",
                         arguments: [weekStart, weekStart.adding(days: 6)]) ?? 0
    }

    /// The oldest day the database knows the learner was here: first study day or first answer.
    public static func earliestDay(db: Database) throws -> LocalDate? {
        let a = try LocalDate.fetchOne(db, sql: "SELECT MIN(day) FROM streak_day")
        let b = try LocalDate.fetchOne(db, sql: "SELECT MIN(answered_on) FROM review_log")
        return [a, b].compactMap { $0 }.min()
    }
}
