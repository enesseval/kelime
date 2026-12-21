import Foundation
import GRDB
import Testing
@testable import KelimeCore

/// docs/V1_4_3_PLAN.md section 10: word score rules, first-score migration, 7/3 selection.
struct WordScoreTests {
    let day1 = LocalDate(year: 2026, month: 12, day: 1)
    let day2 = LocalDate(year: 2026, month: 12, day: 2)

    func run(_ events: [(LearningEvent, LocalDate)], from start: CardState = CardState(cardID: "a")) -> CardState {
        events.reduce(start) { LearningRules.apply($1.0, to: $0, on: $1.1) }
    }

    @Test func aNewWordStartsAtOne() {
        #expect(CardState(cardID: "a").score == 1)
    }

    @Test func correctAnswersAddOneUpToTenAndTwoPerDay() {
        var s = run([(.answered(correct: true), day1)])
        #expect(s.score == 2)
        // The same day gains one more, then nothing: 2 per word per day.
        s = run([(.answered(correct: true), day1), (.answered(correct: true), day1)], from: s)
        #expect(s.score == 3)
        s = run([(.answered(correct: true), day1)], from: s)
        #expect(s.score == 3)
        s = run([(.answered(correct: true), day2)], from: s)
        #expect(s.score == 4)
        var high = CardState(cardID: "h", state: .learned, score: 10)
        high = run([(.answered(correct: true), day1)], from: high)
        #expect(high.score == 10)
    }

    @Test func aWrongAnswerOrHintDropsToZeroUpToThreeAndByThreeAbove() {
        for score in 0...3 {
            let s = run([(.answered(correct: false), day1)], from: CardState(cardID: "a", state: .learned, score: score))
            #expect(s.score == 0, "score \(score)")
        }
        #expect(run([(.answered(correct: false), day1)], from: CardState(cardID: "a", state: .learned, score: 4)).score == 1)
        #expect(run([(.answered(correct: false), day1)], from: CardState(cardID: "a", state: .learned, score: 7)).score == 4)
        #expect(run([(.hintUsed, day1)], from: CardState(cardID: "a", state: .learned, score: 10)).score == 7)
        #expect(run([(.hintUsed, day1)], from: CardState(cardID: "a", state: .learned, score: 2)).score == 0)
    }

    @Test func knownIsAtLeastSevenAndStrugglingIsZero() {
        #expect(run([(.markedKnown, day1)]).score == 7)
        #expect(run([(.markedKnown, day1)], from: CardState(cardID: "a", state: .learned, score: 9)).score == 9)
        #expect(run([(.markedStruggling, day1)], from: CardState(cardID: "a", state: .learned, score: 9)).score == 0)
    }

    @Test func theStateRulesAreUnchanged() {
        // The score never changes what state a word is in.
        let s = run([(.answered(correct: true), day1)])
        #expect(s.state == .learned && s.correctStreak == 1)
        let w = run([(.answered(correct: false), day1)])
        #expect(w.state == .struggling && w.correctStreak == 0 && w.score == 0)
    }

    @Test func firstScoreFromTheState() {
        #expect(WordScore.initial(state: .new, streak: 0) == 1)
        #expect(WordScore.initial(state: .struggling, streak: 0) == 0)
        #expect(WordScore.initial(state: .struggling, streak: 1) == 1)
        #expect(WordScore.initial(state: .learned, streak: 0) == 5)
        #expect(WordScore.initial(state: .learned, streak: 3) == 8)
        #expect(WordScore.initial(state: .learned, streak: 9) == 10)
    }

    @Test func migrationComputesTheFirstScoreOfExistingWords() throws {
        // Open a database at schema v8, add rows, then migrate to the newest.
        let queue = try DatabaseQueue()
        var old = Migrations.migrator
        try old.migrate(queue, upTo: "v8")
        try queue.write { db in
            let rows: [(String, String, Int)] = [("n", "new", 0), ("s0", "struggling", 0), ("s1", "struggling", 1), ("l0", "learned", 0), ("l3", "learned", 3), ("l9", "learned", 9)]
            for (id, state, streak) in rows {
                try db.execute(sql: "INSERT INTO card_state (card_id, state, correct_streak) VALUES (?, ?, ?)", arguments: [id, state, streak])
            }
        }
        try Migrations.migrator.migrate(queue)
        let scores = try queue.read { db in
            try Dictionary(uniqueKeysWithValues: Row.fetchAll(db, sql: "SELECT card_id, score FROM card_state").map { ($0["card_id"] as String, $0["score"] as Int) })
        }
        #expect(scores == ["n": 1, "s0": 0, "s1": 1, "l0": 5, "l3": 8, "l9": 10])
    }

    @Test func scoreIsStoredThroughTheLearningStore() throws {
        let db = try AppDatabase.inMemory()
        let clock = AppClock.fixed(try! Date("2026-12-01T09:00:00Z", strategy: .iso8601), timeZone: TimeZone(identifier: "Europe/Istanbul")!)
        let state = try db.writer.write { db in
            try LearningStore.record(.answered(correct: true), cardID: "x", source: .quickReview, clock: clock, db: db)
            return try LearningStore.record(.answered(correct: true), cardID: "x", source: .quickReview, clock: clock, db: db)
        }
        #expect(state.score == 3)
        let stored = try db.reader.read { try LearningStore.state(of: "x", db: $0) }
        #expect(stored.score == 3 && stored.gainCount == 2)
    }

    // MARK: Selection

    func words(low: Int, high: Int) -> [ScoredWord] {
        (0..<low).map { ScoredWord(id: "l\($0)", score: $0 % 4, lastSeen: "2026-11-\(String(format: "%02d", $0 % 28 + 1))") }
            + (0..<high).map { ScoredWord(id: "h\($0)", score: 4 + $0 % 7, lastSeen: "2026-10-\(String(format: "%02d", $0 % 28 + 1))") }
    }

    @Test func tenWordRoundIsSevenLowAndThreeHigh() {
        var rng = SeededGenerator(seed: 1)
        for _ in 0..<50 {
            let round = RoundSelection.pick(words(low: 40, high: 40), count: 10, using: &rng)
            #expect(round.count == 10 && Set(round).count == 10)
            #expect(round.filter { $0.hasPrefix("l") }.count == 7)
            #expect(round.filter { $0.hasPrefix("h") }.count == 3)
        }
        // The share holds for other round sizes: 30% rounded.
        #expect(RoundSelection.highCount(of: 10) == 3)
        #expect(RoundSelection.highCount(of: 15) == 5)
        #expect(RoundSelection.highCount(of: 6) == 2)
    }

    @Test func lowsAreTheLowestScoresAndTiesGoToTheLongestUnseen() {
        var rng = SeededGenerator(seed: 2)
        let pool = [
            ScoredWord(id: "z-new", score: 0, lastSeen: "2026-12-01"), ScoredWord(id: "z-old", score: 0, lastSeen: "2026-01-01"),
            ScoredWord(id: "z-never", score: 0, lastSeen: ""), ScoredWord(id: "one", score: 1, lastSeen: "2026-01-01"),
            ScoredWord(id: "two", score: 2), ScoredWord(id: "three", score: 3), ScoredWord(id: "three2", score: 3),
            ScoredWord(id: "ten", score: 10, lastSeen: "2026-12-01"), ScoredWord(id: "five", score: 5, lastSeen: "2026-02-01"),
            ScoredWord(id: "six", score: 6, lastSeen: "2026-03-01"), ScoredWord(id: "seven", score: 7, lastSeen: "2026-04-01"),
        ]
        let order = RoundSelection.order(pool, using: &rng)
        #expect(Array(order.prefix(3)) == ["z-never", "z-old", "z-new"])
        // Of the first ten: seven lows, then the three highs that were seen longest ago.
        #expect(Set(order.prefix(10).suffix(3)) == ["five", "six", "seven"])
    }

    @Test func noHighWordsMeansAllTenAreLow_noLowWordsMeansAllHigh() {
        var rng = SeededGenerator(seed: 3)
        let lows = RoundSelection.pick(words(low: 30, high: 0), count: 10, using: &rng)
        #expect(lows.count == 10 && lows.allSatisfy { $0.hasPrefix("l") })
        let highs = RoundSelection.pick(words(low: 0, high: 30), count: 10, using: &rng)
        #expect(highs.count == 10 && highs.allSatisfy { $0.hasPrefix("h") })
    }

    @Test func aSmallPoolGivesWhatThereIs() {
        var rng = SeededGenerator(seed: 4)
        let few = RoundSelection.pick(words(low: 2, high: 1), count: 10, using: &rng)
        #expect(Set(few) == ["l0", "l1", "h0"])
        #expect(RoundSelection.pick([], count: 10, using: &rng).isEmpty)
    }

    @Test func theLastTwoRoundsStayOut() throws {
        let db = try AppDatabase.inMemory()
        let file = try ContentImporter.decode(Data(contentsOf: TestSupport.bundledCardsURL))
        try db.writer.write { db in try ContentImporter.apply(file, in: db, progress: { _ in }) }
        var rng = SeededGenerator(seed: 9)
        var history: [[String]] = []
        for _ in 0..<6 {
            let round = try db.reader.read { db in try QuickReview.makeQuestions(db: db, using: &rng) }.map(\.id)
            try db.writer.write { db in try QuickReview.rememberRound(db: db, ids: round) }
            for earlier in history.suffix(2) { #expect(Set(round).isDisjoint(with: earlier)) }
            history.append(round)
        }
    }

    @Test func theMistakesRoundTakesTheLowestScoreFirst() throws {
        let db = try AppDatabase.inMemory()
        try db.writer.write { db in
            for (i, score) in [3, 0, 2, 0, 1].enumerated() {
                try CardState(cardID: "m\(i)", state: .struggling, lastAnsweredOn: LocalDate(year: 2026, month: 12, day: 1 + i), score: score).insert(db)
            }
        }
        var rng = SeededGenerator(seed: 1)
        let ids = try db.reader.read { try Mistakes.roundCardIDs(db: $0, isPro: true, using: &rng) }
        // Score 0 first (m1 answered earlier than m3), then 1, 2, 3.
        #expect(ids == ["m1", "m3", "m4", "m2", "m0"])
    }
}
