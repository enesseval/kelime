import Foundation
import GRDB
import Testing
@testable import KelimeCore

struct MistakesTests {
    let istanbul = TimeZone(identifier: "Europe/Istanbul")!
    let base = try! Date("2026-12-10T09:00:00Z", strategy: .iso8601)
    func clock(day n: Int, minute: Int = 0) -> AppClock {
        .fixed(base.addingTimeInterval(TimeInterval(n * 86_400 + minute * 60)), timeZone: istanbul)
    }
    func day(_ n: Int) -> LocalDate { LocalDate(base.addingTimeInterval(TimeInterval(n * 86_400)), calendar: clock(day: 0).calendar) }

    func makeDatabase() throws -> AppDatabase {
        let db = try AppDatabase.inMemory()
        let file = try ContentImporter.decode(Data(contentsOf: TestSupport.bundledCardsURL))
        try db.writer.write { db in try ContentImporter.apply(file, in: db, progress: { _ in }) }
        return db
    }

    func answer(_ db: AppDatabase, _ id: String, _ correct: Bool, day n: Int, minute: Int = 0, source: ReviewSource = .quickReview) throws {
        try db.writer.write { db in
            _ = try LearningStore.record(.answered(correct: correct), cardID: id, source: source, clock: clock(day: n, minute: minute), db: db)
        }
    }

    func ids(_ db: AppDatabase) throws -> [String] {
        try db.reader.read { db in try Mistakes.entries(db: db).map(\.cardID) }
    }

    /// Only the words that entered by the rule (the `mistake` table), not the merged list.
    func entered(_ db: AppDatabase) throws -> [String] {
        try db.reader.read { db in try String.fetchAll(db, sql: "SELECT card_id FROM mistake ORDER BY card_id") }
    }

    // 1
    @Test func wrongEntersTwoCorrectDaysLeave() throws {
        let db = try makeDatabase()
        try answer(db, "b1-curious", false, day: 0)
        #expect(try ids(db) == ["b1-curious"])
        try answer(db, "b1-curious", true, day: 0, minute: 5)
        try answer(db, "b1-curious", true, day: 0, minute: 9)
        #expect(try ids(db) == ["b1-curious"])
        try answer(db, "b1-curious", true, day: 1)
        #expect(try ids(db).isEmpty)
    }

    // 2
    @Test func aNewWrongResetsTheCount() throws {
        let db = try makeDatabase()
        try answer(db, "b1-curious", false, day: 0)
        try answer(db, "b1-curious", true, day: 1)
        try answer(db, "b1-curious", false, day: 2)
        try answer(db, "b1-curious", true, day: 3)
        #expect(try ids(db) == ["b1-curious"])
        try answer(db, "b1-curious", true, day: 4)
        #expect(try ids(db).isEmpty)
    }

    @Test func aWrongWidgetAnswerOnlyResetsAListedWord() throws {
        let db = try makeDatabase()
        try answer(db, "b1-curious", false, day: 0, source: .widget)
        #expect(try entered(db).isEmpty)
        try answer(db, "b1-curious", false, day: 0)
        try answer(db, "b1-curious", true, day: 1)
        try answer(db, "b1-curious", false, day: 2, source: .widget)
        try answer(db, "b1-curious", true, day: 3)
        #expect(try entered(db) == ["b1-curious"])
        try answer(db, "b1-curious", true, day: 4)
        #expect(try entered(db).isEmpty)
    }

    // 3
    @Test func aPuzzleHintEnters() throws {
        let db = try makeDatabase()
        try db.writer.write { db in
            _ = try LearningStore.record(.hintUsed, cardID: "b1-curious", source: .puzzle, clock: clock(day: 0), db: db)
        }
        #expect(try ids(db) == ["b1-curious"])
    }

    @Test func widgetPlacementAndWordPageDoNotEnter() throws {
        let db = try makeDatabase()
        try answer(db, "b1-curious", false, day: 0, source: .widget)
        try db.writer.write { db in
            _ = try LearningStore.record(.markedStruggling, cardID: "b1-curious", source: .wordDetail, clock: clock(day: 0), db: db)
        }
        #expect(try entered(db).isEmpty)
    }

    // 4
    @Test func freeRoundTakesTheOldestTenProAll() throws {
        let db = try makeDatabase()
        let cards = try db.reader.read { db in try String.fetchAll(db, sql: "SELECT id FROM card ORDER BY id LIMIT 20") }
        for (i, id) in cards.enumerated() { try answer(db, id, false, day: i, source: .game) }
        let free = try db.reader.read { db in try Mistakes.roundCardIDs(db: db, isPro: false) }
        #expect(free.count == 10)
        #expect(Set(free) == Set(cards.prefix(10)))
        #expect(free.first == cards[0])   // equal scores: the longest unseen first
        let pro = try db.reader.read { db in try Mistakes.roundCardIDs(db: db, isPro: true) }
        #expect(pro.count == 15)
        #expect(pro.first == cards[0] && Set(pro) == Set(cards.prefix(15)))
        let locked = try db.reader.read { db in try Mistakes.lockedIDs(db: db, isPro: false) }
        #expect(locked == Set(cards.suffix(10)))
        #expect(try db.reader.read { db in try Mistakes.lockedIDs(db: db, isPro: true) }.isEmpty)
    }

    // 5
    @Test func importTakesTheLastThirtyDaysOnce() throws {
        let db = try makeDatabase()
        // Written without the live rules: raw log rows, as an older version left them.
        try db.writer.write { db in
            func log(_ id: String, _ correct: Bool, _ n: Int) throws {
                var row = ReviewLog(cardID: id, answeredAt: base.addingTimeInterval(TimeInterval(n * 86_400)), answeredOn: day(n),
                                    correct: correct, source: .quickReview, sessionID: nil)
                try row.insert(db)
            }
            try log("b1-curious", false, -40)   // too old
            try log("a2-borrow", false, -10)
            try log("a2-famous", false, -10)
            try log("a2-famous", true, -9)
            try log("a2-famous", true, -8)      // cleared by two days
            try Mistakes.importHistory(db: db, today: day(0))
            try Mistakes.importHistory(db: db, today: day(0))   // again: the same
        }
        #expect(try ids(db) == ["a2-borrow"])
    }

    // 6
    @Test func cardNeedsThreeWords() {
        #expect(!Mistakes.showsCard(count: 2))
        #expect(Mistakes.showsCard(count: 3))
    }

    @Test func textsAndLimitLine() {
        #expect(Mistakes.roundSummary(correct: 7, words: 9, removed: 2) == "7/9 doğru · 2 kelime listeden çıktı")
        #expect(Mistakes.roundSummary(correct: 7, words: 9, removed: 0) == "7/9 doğru")
        #expect(Mistakes.limitLine(14) == "14 zorlandığın kelime var, ilk 10'unu çalışıyorsun.")
        #expect(Mistakes.proLine(14) == "14 kelimenin hepsini tekrar etmek için Pro")
        #expect(Mistakes.showsLimitLine(count: 11, isPro: false, alreadyShown: false))
        #expect(!Mistakes.showsLimitLine(count: 11, isPro: false, alreadyShown: true))
        #expect(!Mistakes.showsLimitLine(count: 10, isPro: false, alreadyShown: false))
        #expect(!Mistakes.showsLimitLine(count: 30, isPro: true, alreadyShown: false))
    }

    @Test func wordFilterOnlyMistakes() throws {
        let db = try makeDatabase()
        try answer(db, "b1-curious", false, day: 0)
        let items = try db.reader.read { db in
            try WordQueries.list(segment: .all, filter: WordFilter(mistakesOnly: true), db: db)
        }
        #expect(items.map(\.id) == ["b1-curious"])
    }

    @Test func theListMergesStrugglingWords() throws {
        let db = try makeDatabase()
        // A wrong widget answer makes the word struggling: it is in the one list, though not in `mistake`.
        try answer(db, "b1-curious", false, day: 0, source: .widget)
        #expect(try entered(db).isEmpty)
        #expect(try ids(db) == ["b1-curious"])
        #expect(try db.reader.read { db in try Mistakes.count(db: db) } == 1)
        try answer(db, "b1-curious", false, day: 0)
        #expect(try db.reader.read { db in try Mistakes.count(db: db) } == 1)
    }
}
