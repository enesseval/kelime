import Foundation
import Testing
@testable import KelimeCore

/// Kelime Avı: 6-8 words, 8 directions, and a memory of the last three rounds.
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

    @Test func eightShortWordsUseEveryDirectionOnce() throws {
        for seed in 1...10 {
            var rng = SeededGenerator(seed: UInt64(seed))
            let game = try #require(WordSearch.make(cards: cards(20, maxLength: 6, seed: UInt64(seed)), size: 10, wordCount: 8, using: &rng))
            #expect(game.placements.count == 8)
            #expect(Set(game.placements.map(\.direction)).count == 8)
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

    @Test func backwardsWordIsFoundEitherWayAndHintCellIsItsFirstLetter() throws {
        var rng = SeededGenerator(seed: 11)
        let game = try #require(WordSearch.make(cards: cards(20, maxLength: 6), size: 10, wordCount: 8, using: &rng))
        let backwards = game.placements.filter { [.acrossBack, .downBack, .diagonalBack, .risingBack].contains($0.direction) }
        #expect(!backwards.isEmpty)
        for p in backwards {
            #expect(game.placement(spelledBy: p.cells)?.id == p.id)
            #expect(game.placement(spelledBy: Array(p.cells.reversed()))?.id == p.id)
            // The hint shows `start`: the cell of the first letter, the line's right or lower end.
            #expect(game.letter(at: p.start) == p.letters[0])
            #expect(p.start == p.cells.first)
        }
    }

    @Test func memoryRoundTripsThroughSettings() throws {
        let db = try AppDatabase.inMemory()
        let memory = [["a", "b"], ["c"], ["d", "e", "f"]]
        try db.writer.write { try WordSearchRound.remember(memory, in: $0) }
        #expect(try db.reader.read { try WordSearchRound.recent(db: $0) } == memory)
    }
}
