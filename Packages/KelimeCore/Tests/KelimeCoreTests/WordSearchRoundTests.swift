import Foundation
import Testing
@testable import KelimeCore

/// Kelime Avı: 6-8 words, 4 directions, the hint, and a memory of the last three rounds.
struct WordSearchRoundTests {
    /// `count` distinct plain words of 3...`maxLength` letters.
    func cards(_ count: Int, maxLength: Int = 9, seed: UInt64 = 1) -> [Card] {
        var rng = SeededGenerator(seed: seed)
        var seen = Set<String>()
        var result: [Card] = []
        let letters = Array("abcdefghijklmnopqrstuvwxyz")
        while result.count < count {
            let length = Int.random(in: 3...maxLength, using: &rng)
            let word = String((0..<length).map { _ in letters.randomElement(using: &rng)! })
            guard seen.insert(word).inserted else { continue }
            result.append(Card(id: "w-\(word)", word: word, pos: .noun, level: .a1, tr: ["anlam"], exampleEN: "", exampleTR: ""))
        }
        return result
    }

    @Test func roundsHaveSixSevenOrEightWords() throws {
        let pool = cards(60)
        var counts = Set<Int>()
        for seed in 1...30 {
            var rng = SeededGenerator(seed: UInt64(seed))
            let game = try #require(WordSearch.make(cards: Array(pool.shuffled(using: &rng).prefix(24)), size: 10, wordCount: WordSearchRound.wordCounts.randomElement(using: &rng)!, using: &rng))
            #expect(game.placements.count >= 6)
            counts.insert(game.placements.count)
        }
        #expect(counts == [6, 7, 8])
        // The round builder draws the same way.
        var built = Set<Int>()
        for seed in 1...30 {
            var rng = SeededGenerator(seed: UInt64(seed))
            let round = try #require(WordSearchRound.build(recent: [], size: 10, fetch: { _, rng in Array(pool.shuffled(using: &rng).prefix(24)) }, using: &rng))
            built.insert(round.game.placements.count)
        }
        #expect(built == [6, 7, 8])
    }

    @Test func eightShortWordsUseEachOfTheFourDirectionsTwice() throws {
        for seed in 1...10 {
            var rng = SeededGenerator(seed: UInt64(seed))
            let game = try #require(WordSearch.make(cards: cards(20, maxLength: 6, seed: UInt64(seed)), size: 10, wordCount: 8, using: &rng))
            #expect(game.placements.count == 8)
            #expect(Set(game.placements.map(\.direction)) == Set(WordSearch.Direction.allCases))
            #expect(WordSearch.Direction.allCases.count == 4)
            for d in WordSearch.Direction.allCases { #expect(game.placements.filter { $0.direction == d }.count == 2, "seed \(seed)") }
            // Nothing is written backwards: every word reads left to right or top to bottom.
            for p in game.placements {
                let step = p.direction.step
                #expect(step.col >= 0 && (step.col > 0 || step.row > 0))
            }
        }
    }

    @Test func straightWordsStayWithinHalf() throws {
        let pool = cards(60)
        for seed in 1...30 {
            var rng = SeededGenerator(seed: UInt64(seed))
            let target = WordSearchRound.wordCounts[seed % 3]
            let game = try #require(WordSearch.make(cards: Array(pool.shuffled(using: &rng).prefix(24)), size: 10, wordCount: target, using: &rng))
            let straight = game.placements.filter { $0.direction.isStraight }.count
            #expect(straight * 2 <= game.placements.count, "seed \(seed): \(straight) of \(game.placements.count)")
            // At every step, in placement order.
            var running = 0
            for (i, p) in game.placements.enumerated() {
                if p.direction.isStraight { running += 1 }
                #expect(running * 2 <= i + 1, "seed \(seed) step \(i)")
            }
            for p in game.placements {
                #expect(String(p.cells.map { game.letter(at: $0) }) == String(p.letters))
            }
        }
    }

    @Test func fiveRoundsNeverShareWordsWithTheLastThree() throws {
        let pool = cards(60)
        var rng = SeededGenerator(seed: 7)
        var recent: [[String]] = []
        var history: [Set<String>] = []
        for _ in 0..<5 {
            let round = try #require(WordSearchRound.build(recent: recent, size: 10, fetch: { excluded, rng in
                Array(pool.filter { !excluded.contains($0.id) }.shuffled(using: &rng).prefix(24))
            }, using: &rng))
            let ids = Set(round.game.placements.map(\.card.id))
            for earlier in history.suffix(3) { #expect(ids.isDisjoint(with: earlier)) }
            history.append(ids)
            recent = round.memory
            #expect(recent.count <= 3)
            #expect(recent.flatMap { $0 }.count <= 24)
        }
    }

    @Test func smallPoolStillGivesSixWords() throws {
        let pool = cards(8, maxLength: 6)
        var rng = SeededGenerator(seed: 3)
        var recent: [[String]] = []
        for _ in 0..<6 {
            let round = try #require(WordSearchRound.build(recent: recent, size: 10, fetch: { excluded, rng in
                Array(pool.filter { !excluded.contains($0.id) }.shuffled(using: &rng).prefix(24))
            }, using: &rng))
            #expect(round.game.placements.count >= 6)
            recent = round.memory
        }
    }

    /// A small word source (a short list, one unit): the memory must not cap every round at 6.
    @Test func smallSourceStillGivesSevenAndEight() throws {
        for total in [10, 14, 20] {
            let pool = cards(total, maxLength: 7, seed: UInt64(total))
            var rng = SeededGenerator(seed: UInt64(total))
            var recent: [[String]] = []
            var counts: [Int: Int] = [:]
            for _ in 0..<60 {
                let round = try #require(WordSearchRound.build(recent: recent, size: 10, fetch: { excluded, rng in
                    Array(pool.filter { !excluded.contains($0.id) }.shuffled(using: &rng).prefix(24))
                }, using: &rng))
                counts[round.game.placements.count, default: 0] += 1
                recent = round.memory
            }
            for n in WordSearchRound.wordCounts { #expect((counts[n] ?? 0) >= 5, "total \(total): \(counts)") }
        }
    }

    @Test func wordIsFoundDraggedEitherWayAndHintCellIsItsFirstLetter() throws {
        var rng = SeededGenerator(seed: 11)
        let game = try #require(WordSearch.make(cards: cards(20, maxLength: 6), size: 10, wordCount: 8, using: &rng))
        for p in game.placements {
            #expect(game.placement(spelledBy: p.cells)?.id == p.id)
            #expect(game.placement(spelledBy: Array(p.cells.reversed()))?.id == p.id)
            #expect(game.letter(at: p.start) == p.letters[0])
            #expect(p.start == p.cells.first)
        }
    }

    @Test func hintStaysOnOneWordUntilItIsFound() throws {
        var rng = SeededGenerator(seed: 5)
        let game = try #require(WordSearch.make(cards: cards(20, maxLength: 6), size: 10, wordCount: 6, using: &rng))
        var hints = WordSearchHints()
        var found: Set<String> = []
        let first = game.placements[0], second = game.placements[1]
        #expect(hints.buttonTitle(in: game, found: found) == "İlk harfi göster")
        let again = hints.reveal(in: game, found: found)
        #expect(again?.id == first.id)
        #expect(hints.cells(in: game, found: found) == [first.cells[0]])
        #expect(hints.buttonTitle(in: game, found: found) == "Sıradaki harfi göster")
        // Every further press: the same word, one more letter.
        let again2 = hints.reveal(in: game, found: found)
        #expect(again2?.id == first.id)
        #expect(hints.cells(in: game, found: found) == Array(first.cells.prefix(2)))
        // Another word found meanwhile does not move the hint.
        found.insert(second.id)
        #expect(hints.target(in: game, found: found)?.id == first.id)
        // All letters showing: off until the word is found.
        while hints.canReveal(in: game, found: found) { hints.reveal(in: game, found: found) }
        #expect(hints.cells(in: game, found: found) == first.cells)
        let none = hints.reveal(in: game, found: found)
        #expect(none == nil)
        // Found: the next word not found is the target, from its first letter.
        found.insert(first.id)
        #expect(hints.canReveal(in: game, found: found))
        #expect(hints.buttonTitle(in: game, found: found) == "İlk harfi göster")
        let revealed = hints.reveal(in: game, found: found)
        let third = try #require(revealed)
        #expect(third.id == game.placements[2].id)
        #expect(hints.hintedIDs == [first.id, third.id])
        #expect(hints.cells(in: game, found: found) == [third.cells[0]])
    }

    @Test func memoryRoundTripsThroughSettings() throws {
        let db = try AppDatabase.inMemory()
        let memory = [["a", "b"], ["c"], ["d", "e", "f"]]
        try db.writer.write { try WordSearchRound.remember(memory, in: $0) }
        #expect(try db.reader.read { try WordSearchRound.recent(db: $0) } == memory)
    }

    /// The real database pool (GamePool, lengths 3...size-1), 30 rounds: 6, 7 and 8 each at least 5 times.
    @Test func realPoolGivesSixSevenAndEightWords() throws {
        let db = try AppDatabase.inMemory()
        let file = try ContentImporter.decode(Data(contentsOf: TestSupport.bundledCardsURL))
        try db.writer.write { db in try ContentImporter.apply(file, in: db, progress: { _ in }) }
        let clock = AppClock.fixed(try Date("2026-11-04T09:00:00Z", strategy: .iso8601), timeZone: TimeZone(identifier: "Europe/Istanbul")!)
        try db.writer.write { try Curriculum.switchLevel(to: .a1, db: $0) }
        let eligible = try db.reader.read { db -> Int in
            var r = SeededGenerator(seed: 1)
            return try GamePool.cards(count: 10_000, singleWords: true, lengths: 3...9, db: db, today: clock.today, using: &r).count
        }
        print("WSELIGIBLE \(eligible)")
        for size in [9, 10] {
            var rng = SeededGenerator(seed: UInt64(size))
            var counts: [Int: Int] = [:]
            for _ in 0..<30 {
                let made = try #require(try db.reader.read { db in
                    try WordSearchRound.load(db: db, size: size, today: clock.today, using: &rng)
                })
                counts[made.game.placements.count, default: 0] += 1
                try db.writer.write { try WordSearchRound.remember(made.memory, in: $0) }
            }
            print("WSCOUNTS size \(size): \(counts)")
            for n in WordSearchRound.wordCounts { #expect((counts[n] ?? 0) >= 5, "size \(size): \(counts)") }
        }
    }
}
