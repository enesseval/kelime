import Foundation
import GRDB

/// The weekly mini exam of the YDS plan (docs/V1_4_3_PLAN.md §8.4): 20 questions from the exam
/// list, English word -> four Turkish meanings, no timer.
public struct ExamQuizQuestion: Sendable, Equatable, Identifiable {
    public var card: Card
    /// Four Turkish meanings.
    public var options: [String]
    public var correctIndex: Int
    public var id: String { card.id }
}

public enum ExamQuiz {
    public static let questionCount = 20
    public static let learnedShare = 10

    /// Monday of the week (Monday 00:00 - Sunday 23:59).
    public static func weekStart(of day: LocalDate) -> LocalDate {
        // LocalDate has no weekday: take it from a fixed Monday-first Gregorian calendar.
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2
        let date = calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day))!
        let weekday = (calendar.component(.weekday, from: date) + 5) % 7   // Monday = 0
        return day.adding(days: -weekday)
    }

    /// 10 learned + 10 unseen cards of the exam list; when one side runs short the other fills in.
    public static func pickCardIDs(deck: DeckID, db: Database, using rng: inout some RandomNumberGenerator) throws -> [String] {
        guard let filter = CardQueries.deckFilter([deck]) else { return [] }
        func ids(_ condition: SQL) throws -> [String] {
            try String.fetchAll(db, SQLRequest<String>("""
                SELECT c.id FROM card c LEFT JOIN card_state s ON s.card_id = c.id
                WHERE \(filter) AND \(condition)
                """)).shuffled(using: &rng)
        }
        let learned = try ids("s.state = 'learned'")
        let unseen = try ids("COALESCE(s.state, 'new') = 'new'")
        let others = try ids("COALESCE(s.state, 'new') NOT IN ('learned', 'new')")
        var learnedPick = Array(learned.prefix(learnedShare))
        var unseenPick = Array(unseen.prefix(questionCount - learnedShare))
        // Shortfalls: the other side fills, then the remaining cards.
        var spare = Array(learned.dropFirst(learnedPick.count)) + Array(unseen.dropFirst(unseenPick.count))
        spare.shuffle(using: &rng)
        var need = questionCount - learnedPick.count - unseenPick.count
        var picked = learnedPick + unseenPick
        if need > 0 { let more = Array(spare.prefix(need)); picked += more; need -= more.count }
        if need > 0 { picked += Array(others.prefix(need)) }
        learnedPick = []; unseenPick = []
        return picked.shuffled(using: &rng)
    }

    public static func makeQuestions(deck: DeckID, db: Database, using rng: inout some RandomNumberGenerator) throws -> [ExamQuizQuestion] {
        let ids = try pickCardIDs(deck: deck, db: db, using: &rng)
        let cards = Dictionary(uniqueKeysWithValues: try Card.fetchAll(db, keys: ids).map { ($0.id, $0) })
        guard let filter = CardQueries.deckFilter([deck]) else { return [] }
        let pool = try Card.fetchAll(db, SQLRequest<Card>("SELECT c.* FROM card c WHERE \(filter)"))
        var questions: [ExamQuizQuestion] = []
        for id in ids {
            guard let card = cards[id] else { continue }
            let right = card.meaning
            var wrong = Array(Set(pool.filter { $0.id != id }.map(\.meaning).filter { $0 != right && !$0.isEmpty })).sorted().shuffled(using: &rng)
            wrong = Array(wrong.prefix(3))
            var options = wrong + [right]
            options.shuffle(using: &rng)
            questions.append(ExamQuizQuestion(card: card, options: options, correctIndex: options.firstIndex(of: right) ?? 0))
        }
        return questions
    }

    /// Stores a finished exam (a `game_result` row) and counts the streak day (`exam_quiz`).
    public static func record(score: Int, total: Int, clock: AppClock, db: Database) throws {
        try GamePool.recordResult(game: .examQuiz, score: score, total: total, seconds: 0, clock: clock, db: db)
    }

    /// The first result of the week of `day`, in percent; nil when none was played.
    public static func percent(inWeekOf day: LocalDate, db: Database) throws -> Int? {
        let start = weekStart(of: day)
        let row = try Row.fetchOne(db, sql: """
            SELECT score, total FROM game_result WHERE game = ? AND played_on >= ? AND played_on <= ?
            ORDER BY id LIMIT 1
            """, arguments: [StreakSource.examQuiz.rawValue, start, start.adding(days: 6)])
        guard let row, (row["total"] as Int) > 0 else { return nil }
        return (row["score"] as Int) * 100 / (row["total"] as Int)
    }

    public static func thisWeek(today: LocalDate, db: Database) throws -> Int? { try percent(inWeekOf: today, db: db) }
    /// The most recent earlier week that has a result, even if weeks were skipped in between.
    public static func lastWeek(today: LocalDate, db: Database) throws -> Int? {
        let start = weekStart(of: today)
        guard let day = try LocalDate.fetchOne(db, sql: "SELECT MAX(played_on) FROM game_result WHERE game = ? AND played_on < ?",
                                               arguments: [StreakSource.examQuiz.rawValue, start]) else { return nil }
        return try percent(inWeekOf: day, db: db)
    }

    // MARK: Texts

    public static let rowTitle = "Bu haftanın mini denemesi · 20 soru"
    public static let startButton = "Başla"
    public static func doneLine(rate: Int, previous: Int?) -> String {
        previous.map { "Bu hafta %\(rate) · geçen hafta %\($0)" } ?? "Bu hafta %\(rate)"
    }
    public static func resultTitle(rate: Int) -> String { "%\(rate) doğru" }
    public static func resultDelta(rate: Int, previous: Int?) -> String {
        guard let previous else { return "İlk denemen. Sonraki haftalar bununla karşılaştırılır." }
        let diff = rate - previous
        if diff == 0 { return "Geçen haftayla aynı" }
        return "Geçen haftadan \(diff > 0 ? "+" : "")\(diff) puan"
    }
    /// Who sees the mini exam: the plan or Pro, with a YDS goal (Pro: any exam goal's own list).
    public static func available(isPro: Bool, planActive: Bool, goal: DeckID?) -> Bool {
        guard let goal else { return false }
        return isPro || (planActive && goal == .yds)
    }
}
