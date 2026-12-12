import Foundation
import GRDB
import Testing
@testable import KelimeCore

/// docs/V1_4_PLAN.md §9.1: puzzles and games do not repeat the last days' / rounds' words.
struct NoRepeatTests {
    let start = LocalDate(year: 2026, month: 10, day: 19)

    func clock(_ day: LocalDate) -> AppClock {
        AppClock.fixed(day.startDate(in: Calendar.current).addingTimeInterval(36_000), timeZone: Calendar.current.timeZone)
    }

    func makeDatabase() throws -> AppDatabase {
        let db = try AppDatabase.inMemory()
        let file = try ContentImporter.decode(Data(contentsOf: TestSupport.bundledCardsURL))
        try db.writer.write { db in
            try ContentImporter.apply(file, in: db, progress: { _ in })
            try Preferences(level: .a1, enabledDecks: [.a1]).save(db)
        }
        return db
    }

    @Test func dailyPuzzlesShareNoWordsWithTheLastThreeDays() throws {
        let db = try makeDatabase()
        try db.writer.write { db in
            try Curriculum.makeCurrent("a1-cafe", db: db)
            for id in ["a1-coffee", "a1-milk", "a1-water", "a1-bread", "a1-tea"] { try CardState(cardID: id, state: .struggling).save(db) }
        }
        var history: [Set<String>] = []
        for offset in 0..<10 {
            let day = start.adding(days: offset)
            try db.writer.write { db in try CoursePuzzle.keepToday(clock: clock(day), db: db) }
            let puzzle = try #require(try db.reader.read { db in try CoursePuzzle.stored(level: .a1, day: day, db: db) })
            #expect(CrosswordValidator.isValid(puzzle))
            let ids = Set(puzzle.entries.map(\.cardID))
            for earlier in history.suffix(3) { #expect(ids.isDisjoint(with: earlier), "day \(offset)") }
            history.append(ids)
        }
    }

    /// 12.12 device test (Android): b1-core alone started (41 usable words); day 4 got 5 of day 1's words.
    @Test func b1CoreTenDaysRealContent() throws {
        let db = try AppDatabase.inMemory()
        let file = try ContentImporter.decode(Data(contentsOf: TestSupport.bundledCardsURL))
        try db.writer.write { db in
            try ContentImporter.apply(file, in: db, progress: { _ in })
            try Preferences(level: .b1, enabledDecks: [.b1]).save(db)
            try Curriculum.makeCurrent("b1-core", db: db)
        }
        let unit = try db.reader.read { db in try Curriculum.cards(of: "b1-core", db: db) }
            .filter { $0.isSingleWord && (3...CrosswordGenerator.maxSize).contains($0.word.count) }
        try db.writer.write { db in for card in unit.prefix(5) { try CardState(cardID: card.id, state: .struggling).save(db) } }
        print("B1CORE usable \(unit.count)")
        var history: [Set<String>] = []
        var worst = 0.0
        for offset in 0..<10 {
            let day = start.adding(days: offset)
            let began = Date()
            try db.writer.write { db in try CoursePuzzle.keepToday(clock: clock(day), db: db) }
            let seconds = Date().timeIntervalSince(began)
            worst = max(worst, seconds)
            let puzzle = try #require(try db.reader.read { db in try CoursePuzzle.stored(level: .b1, day: day, db: db) })
            let ids = Set(puzzle.entries.map(\.cardID))
            let overlaps = history.suffix(3).reversed().map { ids.intersection($0).count }
            print("B1CORE day \(offset + 1): \(ids.count) words, overlap with previous days \(overlaps), \(String(format: "%.2f", seconds)) s")
            if let last = history.last { #expect(ids.isDisjoint(with: last), "day \(offset + 1) shares words with the day before") }
            let union = history.suffix(3).reduce(into: Set<String>()) { $0.formUnion($1) }
            #expect(ids.intersection(union).count <= 2, "day \(offset + 1): \(ids.intersection(union).count) words from the last 3 days")
            history.append(ids)
        }
        print("B1CORE worst keepToday \(String(format: "%.2f", worst)) s")
    }

    @Test func aSmallPoolStillGivesAPuzzle() throws {
        let db = try makeDatabase()
        let cafe = try db.reader.read { db in try Curriculum.cards(of: "a1-cafe", db: db) }
            .filter { $0.isSingleWord && (3...CrosswordGenerator.maxSize).contains($0.word.count) }
        #expect(cafe.count > 12)
        try db.writer.write { db in
            try Curriculum.makeCurrent("a1-cafe", db: db)
            // The last three days used all but 12 words of the unit (and other started units are not there).
            let used = cafe.dropLast(12).map(\.id)
            for (i, chunk) in stride(from: 0, to: used.count, by: max(1, used.count / 3 + 1)).map({ Array(used[$0..<min(used.count, $0 + used.count / 3 + 1)]) }).enumerated() {
                let day = start.adding(days: i)
                let fake = Crossword(id: "x", width: 1, height: 1, entries: chunk.enumerated().map {
                    CrosswordEntry(number: $0.offset, direction: .across, row: 0, col: 0, answer: "AAA", cardID: $0.element)
                })
                let text = String(decoding: try JSONEncoder().encode(fake), as: UTF8.self)
                try PuzzleProgress(puzzleKey: CoursePuzzle.gridKey(level: .a1, day: day), cells: text).insert(db)
            }
        }
        let today = start.adding(days: 3)
        let puzzle = try #require(try db.reader.read { db in try CoursePuzzle.daily(level: .a1, day: today, db: db) })
        #expect(CrosswordValidator.isValid(puzzle))
        // It was built; whatever words it has, nothing else was kept in the store.
        #expect(!puzzle.entries.isEmpty)
    }

    /// The worst case for the widget refresh: the last three grids already hold every word of the unit.
    @Test func everyWordRecentStillGivesAPuzzleAndTheTimeIsShort() throws {
        let db = try AppDatabase.inMemory()
        let file = try ContentImporter.decode(Data(contentsOf: TestSupport.bundledCardsURL))
        try db.writer.write { db in
            try ContentImporter.apply(file, in: db, progress: { _ in })
            try Preferences(level: .b1, enabledDecks: [.b1]).save(db)
            try Curriculum.makeCurrent("b1-core", db: db)
        }
        let unit = try db.reader.read { db in try Curriculum.cards(of: "b1-core", db: db) }
            .filter { $0.isSingleWord && (3...CrosswordGenerator.maxSize).contains($0.word.count) }
        try db.writer.write { db in
            for (i, chunk) in stride(from: 0, to: unit.count, by: 14).map({ Array(unit[$0..<min(unit.count, $0 + 14)]) }).enumerated() {
                let fake = Crossword(id: "x", width: 1, height: 1, entries: chunk.enumerated().map {
                    CrosswordEntry(number: $0.offset, direction: .across, row: 0, col: 0, answer: "AAA", cardID: $0.element.id)
                })
                let text = String(decoding: try JSONEncoder().encode(fake), as: UTF8.self)
                try PuzzleProgress(puzzleKey: CoursePuzzle.gridKey(level: .b1, day: start.adding(days: i)), cells: text).insert(db)
            }
        }
        let began = Date()
        let puzzle = try #require(try db.reader.read { db in try CoursePuzzle.daily(level: .b1, day: start.adding(days: 3), db: db) })
        let seconds = Date().timeIntervalSince(began)
        print("B1CORE all-recent: \(puzzle.entries.count) words, \(String(format: "%.2f", seconds)) s")
        #expect(CrosswordValidator.isValid(puzzle))
        #expect(seconds < 5)
    }

    @Test func gridsOfTodayAndLaterDaysDoNotCountAsEarlier() throws {
        let db = try makeDatabase()
        let fake = Crossword(id: "x", width: 1, height: 1, entries: [CrosswordEntry(number: 1, direction: .across, row: 0, col: 0, answer: "AAA", cardID: "a1-milk")])
        let text = String(decoding: try JSONEncoder().encode(fake), as: UTF8.self)
        try db.writer.write { db in
            for offset in [-2, 0, 1, 5] {
                try PuzzleProgress(puzzleKey: CoursePuzzle.gridKey(level: .a1, day: start.adding(days: offset)), cells: text).insert(db)
            }
        }
        let memory = try db.reader.read { db in try PuzzleMemory.recent(prefix: "daily-A1-", before: start, db: db) }
        #expect(memory == ["a1-milk"])
    }

    @Test func personalPuzzlesAvoidTheLastThree() throws {
        let db = try makeDatabase()
        try db.writer.write { db in
            try Curriculum.makeCurrent("a1-cafe", db: db)
            for id in ["a1-coffee", "a1-milk", "a1-water", "a1-bread"] { try CardState(cardID: id, state: .struggling).save(db) }
        }
        var history: [Set<String>] = []
        for offset in 0..<8 {
            let day = start.adding(days: offset)
            let puzzle = try #require(try db.writer.write { db in
                try PersonalPuzzle.make(db: db, clock: clock(day), seed: UInt64(day.dayIndex) &* 7919 &+ 17)
            })
            let ids = Set(puzzle.entries.map(\.cardID))
            for earlier in history.suffix(3) { #expect(ids.isDisjoint(with: earlier), "day \(offset)") }
            history.append(ids)
            let text = String(decoding: try JSONEncoder().encode(puzzle), as: UTF8.self)
            try db.writer.write { db in try PuzzleProgress(puzzleKey: "personal-\(day.string)-grid", cells: text).insert(db) }
        }
    }

    @Test func gamesStartWithOtherCardsThanTheLastRound() throws {
        let db = try makeDatabase()
        try db.writer.write { db in try Curriculum.switchLevel(to: .a1, db: db) }
        let today = start
        for game in [GameRecent.Game.match, .sentence, .gapFill] {
            var rng = SeededGenerator(seed: 21)
            var history: [Set<String>] = []
            for round in 0..<5 {
                let shown: [String] = try db.writer.write { db in
                    var ids: [String]
                    switch game {
                    case .match:
                        let cards = try GameRecent.cards(for: .match, count: 40, needed: GameRecent.needed(.match), db: db, today: today, using: &rng)
                        let g = MatchGame(cards: cards, seed: UInt64(round))
                        ids = Array(Set((g.english + g.turkish).compactMap { $0?.card.id }))
                    case .sentence:
                        let cards = try GameRecent.cards(for: .sentence, count: SentenceGame.pool, needed: GameRecent.needed(.sentence), where: SentenceTokens.usable, db: db, today: today, using: &rng)
                        ids = SentenceGame(cards: cards, using: &rng).items.map(\.card.id)
                    case .gapFill:
                        let cards = try GameRecent.cards(for: .gapFill, count: GapFillGame.pool, needed: GameRecent.needed(.gapFill), where: GapFill.usable, db: db, today: today, using: &rng)
                        ids = Array(try GapFill.questions(db: db, cards: cards, using: &rng).prefix(10).map(\.card.id))
                    }
                    try GameRecent.begin(game, db: db)
                    try GameRecent.shown(ids, game, db: db)
                    return ids
                }
                #expect(shown.count >= 3)
                for earlier in history.suffix(3) { #expect(Set(shown).isDisjoint(with: earlier), "\(game) round \(round)") }
                history.append(Set(shown))
            }
            let kept = try db.reader.read { try GameRecent.rounds(game, db: $0) }
            #expect(kept.count == 3)
        }
    }

    @Test func aTinySourceStillGivesARound() throws {
        let db = try makeDatabase()
        try db.writer.write { db in
            try Curriculum.switchLevel(to: .a1, db: db)
            // Everything the pool can give counts as shown a moment ago.
            var rng = SeededGenerator(seed: 1)
            let all = try GamePool.cards(count: 10_000, singleWords: false, db: db, today: start, using: &rng).map(\.id)
            try GameRecent.begin(.match, db: db)
            try GameRecent.shown(all, .match, db: db)
            try GameRecent.begin(.match, db: db)
            try GameRecent.shown(Array(all.prefix(5)), .match, db: db)
        }
        var rng = SeededGenerator(seed: 2)
        let cards = try db.reader.read { try GameRecent.cards(for: .match, count: 40, needed: GameRecent.needed(.match), db: $0, today: start, using: &rng) }
        #expect(cards.count >= MatchGame.boardSize)
    }
}
