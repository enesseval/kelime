import Foundation
import GRDB

/// "Yanlışlarım" (docs/V1_4_3_PLAN.md §6): the words the learner got wrong, collected on their own.
/// A word enters on a wrong answer in Quick Review or a game, or when a puzzle word is opened with
/// a hint; it leaves after correct answers on two different days since its last wrong answer.
public enum Mistakes {
    public static let freeLimit = 10
    public static let roundMax = 15
    public static let cardMinimum = 3
    public static let importDays = 30
    public static let daysToClear = 2

    /// Sources whose wrong answers count (placement test, the widget and word pages do not).
    static let entrySources: Set<ReviewSource> = [.quickReview, .game, .sentence, .gapFill, .examQuiz]

    public struct Entry: Equatable, Sendable {
        public var cardID: String
        public var enteredOn: LocalDate
        public var lastWrongAt: Date
    }

    /// Called for every learning event. Returns nothing; the table is the state.
    public static func record(_ event: LearningEvent, cardID: String, source: ReviewSource,
                              now: Date, today: LocalDate, db: Database) throws {
        switch event {
        case .answered(let correct):
            if correct {
                try noteCorrect(cardID, on: today, db: db)
            } else if entrySources.contains(source) {
                try noteWrong(cardID, at: now, on: today, db: db)
            } else if source == .widget {
                // A wrong widget answer adds nothing, but a listed word starts counting again.
                try db.execute(sql: "UPDATE mistake SET correct_days = 0, last_correct_on = NULL WHERE card_id = ?", arguments: [cardID])
            }
        case .hintUsed:
            if source == .puzzle { try noteWrong(cardID, at: now, on: today, db: db) }
        case .markedKnown, .markedStruggling:
            break
        }
    }

    static func noteWrong(_ id: String, at now: Date, on today: LocalDate, db: Database) throws {
        try db.execute(sql: """
            INSERT INTO mistake (card_id, entered_on, last_wrong_at, last_wrong_on, correct_days, last_correct_on)
            VALUES (?, ?, ?, ?, 0, NULL)
            ON CONFLICT(card_id) DO UPDATE SET last_wrong_at = excluded.last_wrong_at,
                last_wrong_on = excluded.last_wrong_on, correct_days = 0, last_correct_on = NULL
            """, arguments: [id, today, now, today])
    }

    static func noteCorrect(_ id: String, on today: LocalDate, db: Database) throws {
        guard let row = try Row.fetchOne(db, sql: "SELECT correct_days, last_correct_on FROM mistake WHERE card_id = ?", arguments: [id]) else { return }
        let last: LocalDate? = row["last_correct_on"]
        guard last != today else { return }
        let days = (row["correct_days"] as Int) + 1
        if days >= daysToClear {
            try db.execute(sql: "DELETE FROM mistake WHERE card_id = ?", arguments: [id])
        } else {
            try db.execute(sql: "UPDATE mistake SET correct_days = ?, last_correct_on = ? WHERE card_id = ?", arguments: [days, today, id])
        }
    }

    /// First launch of 1.4.3: the wrong answers of the last 30 days from the answer log, run
    /// through the same rules.
    public static func importHistory(db: Database, today: LocalDate) throws {
        try db.execute(sql: "DELETE FROM mistake")
        let rows = try Row.fetchAll(db, sql: """
            SELECT card_id, answered_at, answered_on, correct, source FROM review_log
            WHERE answered_on >= ? ORDER BY answered_at, id
            """, arguments: [today.adding(days: -importDays)])
        for row in rows {
            let id: String = row["card_id"]
            let day: LocalDate = row["answered_on"]
            if row["correct"] as Bool {
                try noteCorrect(id, on: day, db: db)
            } else if let source = ReviewSource(rawValue: row["source"]), entrySources.contains(source) {
                try noteWrong(id, at: row["answered_at"], on: day, db: db)
            }
        }
    }

    /// The one list "Zorlandığın kelimeler" (cihaz testi sonrası, 22.12): the words that entered by
    /// the rule above together with the words whose state is "struggling". Oldest entry first.
    public static func entries(db: Database) throws -> [Entry] {
        var list = try Row.fetchAll(db, sql: "SELECT card_id, entered_on, last_wrong_at FROM mistake")
            .map { Entry(cardID: $0["card_id"], enteredOn: $0["entered_on"], lastWrongAt: $0["last_wrong_at"]) }
        let known = Set(list.map(\.cardID))
        let fallback = LocalDate(year: 2026, month: 1, day: 1)
        for row in try Row.fetchAll(db, sql: "SELECT card_id, last_answered_on FROM card_state WHERE state = 'struggling'") {
            let id: String = row["card_id"]
            guard !known.contains(id) else { continue }
            let day: LocalDate = (row["last_answered_on"] as LocalDate?) ?? fallback
            list.append(Entry(cardID: id, enteredOn: day, lastWrongAt: day.startDate(in: .current)))
        }
        // Words of a language not being learned, and locked ones, leave the reviews and the count.
        let hidden = try HiddenWords.ids(db: db)
        list.removeAll { hidden.contains($0.cardID) }
        return list.sorted { ($0.enteredOn.string, $0.lastWrongAt, $0.cardID) < ($1.enteredOn.string, $1.lastWrongAt, $1.cardID) }
    }

    /// The size of that list: the number Bugün calls "zorlanılan".
    public static func count(db: Database) throws -> Int {
        let ids = try String.fetchAll(db, sql: "SELECT card_id FROM mistake UNION SELECT card_id FROM card_state WHERE state = 'struggling'")
        let hidden = try HiddenWords.ids(db: db)
        return hidden.isEmpty ? ids.count : ids.filter { !hidden.contains($0) }.count
    }

    /// The words a round draws from: Pro, all; free, the oldest 10.
    static func available(_ entries: [Entry], isPro: Bool) -> [Entry] {
        isPro ? entries : Array(entries.prefix(freeLimit))
    }

    /// Card ids of a round: at most 15, from the learner's own list only, the lowest word score
    /// first (docs/V1_4_3_PLAN.md section 10.2); equal scores go to the longest unseen, then random.
    public static func roundCardIDs(db: Database, isPro: Bool) throws -> [String] {
        var rng = SystemRandomNumberGenerator()
        return try roundCardIDs(db: db, isPro: isPro, using: &rng)
    }

    public static func roundCardIDs(db: Database, isPro: Bool, using rng: inout some RandomNumberGenerator) throws -> [String] {
        let ids = available(try entries(db: db), isPro: isPro).map(\.cardID)
        guard !ids.isEmpty else { return [] }
        let marks = Array(repeating: "?", count: ids.count).joined(separator: ",")
        let rows = try Row.fetchAll(db, sql: """
            SELECT card_id, score, MAX(COALESCE(last_answered_on, ''), COALESCE(substr(last_shown_at, 1, 10), '')) AS seen
            FROM card_state WHERE card_id IN (\(marks))
            """, arguments: StatementArguments(ids))
        var known: [String: ScoredWord] = [:]
        for row in rows {
            let id: String = row["card_id"]
            known[id] = ScoredWord(id: id, score: row["score"], lastSeen: row["seen"] ?? "")
        }
        // A listed word without a state row has never been answered: it counts as new.
        let words = ids.map { known[$0] ?? ScoredWord(id: $0, score: WordScore.newWord) }
        let shuffled = words.shuffled(using: &rng).enumerated()
        return shuffled.sorted { ($0.element.score, $0.element.lastSeen, $0.offset) < ($1.element.score, $1.element.lastSeen, $1.offset) }
            .prefix(roundMax).map(\.element.id)
    }

    /// Words a free learner sees locked (the 11th onward).
    public static func lockedIDs(db: Database, isPro: Bool) throws -> Set<String> {
        guard !isPro else { return [] }
        return Set(try entries(db: db).dropFirst(freeLimit).map(\.cardID))
    }

    /// How many of `ids` are still in the list.
    public static func remaining(of ids: [String], db: Database) throws -> Int {
        guard !ids.isEmpty else { return 0 }
        let marks = Array(repeating: "?", count: ids.count).joined(separator: ",")
        return try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM (SELECT card_id FROM mistake UNION SELECT card_id FROM card_state WHERE state = 'struggling') WHERE card_id IN (\(marks))", arguments: StatementArguments(ids)) ?? 0
    }

    // MARK: Texts and rules

    public static let cardTitle = "Zorlandığın kelimeler"
    public static func cardLine(_ n: Int) -> String { "\(n) kelime seni bekliyor" }
    public static let cardButton = "Tekrar et"
    public static func playTitle(_ n: Int) -> String { "Zorlandıkların · \(n)" }
    public static let playEmptyLine = "Zorlandığın kelimeler burada toplanır"
    public static func proLine(_ n: Int) -> String { "\(n) kelimenin hepsini tekrar etmek için Pro" }
    public static func limitLine(_ n: Int) -> String { "\(n) zorlandığın kelime var, ilk 10'unu çalışıyorsun." }

    public static func showsCard(count: Int) -> Bool { count >= cardMinimum }

    /// "{d}/{N} doğru · {k} kelime listeden çıktı"; the second part is left out for 0.
    public static func roundSummary(correct: Int, words: Int, removed: Int) -> String {
        removed > 0 ? "\(correct)/\(words) doğru · \(removed) kelime listeden çıktı" : "\(correct)/\(words) doğru"
    }

    /// The free-limit line at the end of a round: once, when the list passed 10.
    public static func showsLimitLine(count: Int, isPro: Bool, alreadyShown: Bool) -> Bool {
        !isPro && count > freeLimit && !alreadyShown
    }
}
