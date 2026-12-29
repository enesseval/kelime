import Foundation
import GRDB

/// Kelime Avı: English words hidden in a letter grid, found from their Turkish meanings.
/// Words run in 4 directions: across, down, down-right and up-right. A drag is accepted either way.
public struct WordSearch: Sendable, Equatable {
    public struct Point: Hashable, Sendable, Codable {
        public var row: Int
        public var col: Int
        public init(row: Int, col: Int) { self.row = row; self.col = col }
    }

    /// Words read left to right or top to bottom only: no word is written backwards.
    public enum Direction: CaseIterable, Sendable, Codable {
        /// Left to right, top to bottom, down-right, up-right.
        case across, down
        case diagonal, rising

        var step: (row: Int, col: Int) {
            switch self {
            case .across: (0, 1)
            case .down: (1, 0)
            case .diagonal: (1, 1)
            case .rising: (-1, 1)
            }
        }

        /// Plain horizontal or vertical.
        var isStraight: Bool { step.row == 0 || step.col == 0 }
    }

    public struct Placement: Sendable, Equatable, Identifiable {
        public var card: Card
        /// Upper-case ASCII letters of the word.
        public var letters: [Character]
        public var start: Point
        public var direction: Direction
        public var id: String { card.id }

        public var cells: [Point] {
            let step = direction.step
            return letters.indices.map { Point(row: start.row + step.row * $0, col: start.col + step.col * $0) }
        }
    }

    public let size: Int
    /// `grid[row][col]`.
    public let grid: [[Character]]
    public let placements: [Placement]

    public func letter(at point: Point) -> Character { grid[point.row][point.col] }

    /// The placement whose cells are exactly `cells` (in either order), if any.
    public func placement(matching cells: [Point]) -> Placement? {
        placements.first { $0.cells == cells || $0.cells == cells.reversed() }
    }

    /// The word `cells` spell, read in either direction: its own placement, or another line
    /// that happens to spell a hidden word (filler letters can repeat one by chance). `skip`
    /// leaves out words already found.
    public func placement(spelledBy cells: [Point], skip: Set<String> = []) -> Placement? {
        if let exact = placement(matching: cells), !skip.contains(exact.id) { return exact }
        let forward = cells.map { letter(at: $0) }
        let backward = Array(forward.reversed())
        return placements.first { !skip.contains($0.id) && ($0.letters == forward || $0.letters == backward) }
    }

    /// Cells on the straight line from `start` to `end` when it is a row, column or 45° line;
    /// otherwise nil. The selection a finger drag makes.
    public static func line(from start: Point, to end: Point) -> [Point]? {
        let dr = end.row - start.row, dc = end.col - start.col
        guard dr == 0 || dc == 0 || abs(dr) == abs(dc) else { return nil }
        let steps = max(abs(dr), abs(dc))
        let sr = dr.signum(), sc = dc.signum()
        return (0...steps).map { Point(row: start.row + sr * $0, col: start.col + sc * $0) }
    }

    /// Builds a grid of `wordCount` words (fewer only when they do not fit; nil under 3) chosen
    /// at random from `cards`; no longest-first selection. The chosen words are placed longest
    /// first, a word that fits nowhere is replaced by the next card. For each word the direction is
    /// picked first, among the least used so far that still have room, then a random spot in it.
    /// Horizontal plus vertical words never pass half of the words placed so far, at any step, while a diagonal fits.
    /// Deterministic for a given generator.
    public static func make(
        cards: [Card],
        size: Int = 8,
        wordCount: Int = 6,
        using rng: inout some RandomNumberGenerator
    ) -> WordSearch? {
        var grid = [[Character?]](repeating: [Character?](repeating: nil, count: size), count: size)
        var placements: [Placement] = []
        let shuffled = cards
            .filter { $0.isGridWord && $0.word.count >= 3 && $0.word.count <= size }
            .shuffled(using: &rng)
        let chosen = shuffled.prefix(wordCount).sorted { ($0.word.count, $1.id) > ($1.word.count, $0.id) }
        let queue = chosen + shuffled.dropFirst(wordCount)
        var used: [Direction: Int] = [:]
        var straight = 0
        for card in queue where placements.count < wordCount {
            let letters = card.gridLetters
            var spots: [Direction: [Point]] = [:]
            for direction in Direction.allCases {
                let step = direction.step
                let reach = letters.count - 1
                var list: [Point] = []
                for row in 0..<size {
                    for col in 0..<size {
                        let endRow = row + step.row * reach, endCol = col + step.col * reach
                        guard (0..<size).contains(endRow), (0..<size).contains(endCol) else { continue }
                        var fits = true
                        for i in letters.indices {
                            if let existing = grid[row + step.row * i][col + step.col * i], existing != letters[i] { fits = false; break }
                        }
                        if fits { list.append(Point(row: row, col: col)) }
                    }
                }
                if !list.isEmpty { spots[direction] = list }
            }
            var allowed = Array(spots.keys)
            // Straight words never pass half of those placed so far (so the first, longest word is diagonal).
            if (straight + 1) * 2 > placements.count + 1 {
                let diagonals = allowed.filter { !$0.isStraight }
                if !diagonals.isEmpty { allowed = diagonals }
            }
            guard let least = allowed.map({ used[$0, default: 0] }).min() else { continue }
            let pool = allowed.filter { used[$0, default: 0] == least }
            // `allCases` order keeps the pick reproducible whatever the dictionary's order.
            let direction = Direction.allCases.filter(pool.contains).randomElement(using: &rng)!
            let start = spots[direction]!.randomElement(using: &rng)!
            let placement = Placement(card: card, letters: letters, start: start, direction: direction)
            for (i, cell) in placement.cells.enumerated() { grid[cell.row][cell.col] = letters[i] }
            placements.append(placement)
            used[direction, default: 0] += 1
            if direction.isStraight { straight += 1 }
        }
        guard placements.count >= 3 else { return nil }
        // All 26 letters: a missing one (Q, W, X) would give away any word that contains it.
        // A round fills with its language's own letters too, or those would give their words away.
        let extra = Set(chosen.compactMap(\.language)).map(\.gridLetters).sorted().joined()
        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ" + extra)
        let filled = grid.map { row in row.map { $0 ?? alphabet.randomElement(using: &rng)! } }
        return WordSearch(size: size, grid: filled, placements: placements)
    }
}

/// One Kelime Avı round: 6, 7 or 8 words, kept apart from the last three rounds' words.
public enum WordSearchRound {
    public static let wordCounts = [6, 7, 8]
    public static let memoryRounds = 3
    public static let poolSize = 24

    /// Builds a round. `recent` holds the card ids of the last rounds, oldest first; `fetch`
    /// gives the pool (up to `poolSize` eligible cards) without the ids it is told to leave out.
    /// When leaving out all of `recent` leaves fewer eligible cards than the round's target (6, 7
    /// or 8), the oldest round's cards come back first, then the next, until the pool fits the
    /// target or nothing is left out; a small pool must not cap every round at 6. The target
    /// then drops to what the pool allows, never under 6, so a round is never empty. Returns the game and the
    /// updated memory (the cards actually placed are appended, at most 3 rounds kept).
    public static func build<R: RandomNumberGenerator>(
        recent: [[String]],
        size: Int,
        fetch: (Set<String>, inout R) throws -> [Card],
        using rng: inout R
    ) rethrows -> (game: WordSearch, memory: [[String]])? {
        let target = wordCounts.randomElement(using: &rng)!
        var pool: [Card] = []
        for released in 0...recent.count {
            pool = try fetch(Set(recent.dropFirst(released).flatMap { $0 }), &rng)
            if pool.count >= target { break }
        }
        guard let game = WordSearch.make(cards: pool, size: size, wordCount: target, using: &rng) else { return nil }
        let memory = Array((recent + [game.placements.map(\.card.id)]).suffix(memoryRounds))
        return (game, memory)
    }

    public static func recent(db: Database) throws -> [[String]] {
        (try Settings.string(.wordSearchRecent, in: db) ?? "")
            .split(separator: ";").map { $0.split(separator: ",").map(String.init) }.filter { !$0.isEmpty }
    }

    public static func remember(_ memory: [[String]], in db: Database) throws {
        try Settings.set(.wordSearchRecent, memory.map { $0.joined(separator: ",") }.joined(separator: ";"), in: db)
    }

    /// Reads the memory and builds a round from the study-order pool. The caller writes the
    /// returned memory with `remember` when the round opens.
    public static func load<R: RandomNumberGenerator>(
        db: Database, size: Int, today: LocalDate, using rng: inout R
    ) throws -> (game: WordSearch, memory: [[String]])? {
        let recent = try recent(db: db)
        return try build(recent: recent, size: size, fetch: { excluded, rng in
            try GamePool.cards(count: poolSize, singleWords: false, gridWords: true, lengths: 3...(size - 1), excluding: excluded, db: db, today: today, using: &rng)
        }, using: &rng)
    }
}

/// Kelime Avı hints: each press reveals the next letter of the same word until it is found.
/// The first press shows the first letter of the first word not found yet; later presses show
/// the 2nd, 3rd... letter of that word; once it is found the next word is the target. When every
/// letter of the target is showing, the button is off until the word is found.
public struct WordSearchHints: Sendable, Equatable {
    /// Letters showing per word id (a word that was hinted keeps its count after it is found).
    public private(set) var revealed: [String: Int] = [:]

    public init() {}

    /// Words that got at least one hint (the result's hint count; the score takes one point off each).
    public var hintedIDs: Set<String> { Set(revealed.filter { $0.value > 0 }.keys) }

    /// The word the next press works on: the one being hinted and not found, else the first not found.
    public func target(in game: WordSearch, found: Set<String>) -> WordSearch.Placement? {
        game.placements.first { !found.contains($0.id) && revealed[$0.id, default: 0] > 0 }
            ?? game.placements.first { !found.contains($0.id) }
    }

    public func canReveal(in game: WordSearch, found: Set<String>) -> Bool {
        guard let target = target(in: game, found: found) else { return false }
        return revealed[target.id, default: 0] < target.letters.count
    }

    /// The button's text: "İlk harfi göster", or "Sıradaki harfi göster" once a letter of the target shows.
    public func buttonTitle(in game: WordSearch, found: Set<String>) -> String {
        guard let target = target(in: game, found: found), revealed[target.id, default: 0] > 0 else { return "İlk harfi göster" }
        return "Sıradaki harfi göster"
    }

    /// Reveals one more letter of the target; returns the word it belongs to, nil when off.
    @discardableResult
    public mutating func reveal(in game: WordSearch, found: Set<String>) -> WordSearch.Placement? {
        guard canReveal(in: game, found: found), let target = target(in: game, found: found) else { return nil }
        revealed[target.id, default: 0] += 1
        return target
    }

    /// Cells showing a hint: the first `n` letters of every hinted word not found yet.
    public func cells(in game: WordSearch, found: Set<String>) -> [WordSearch.Point] {
        game.placements.filter { !found.contains($0.id) }.flatMap { Array($0.cells.prefix(revealed[$0.id, default: 0])) }
    }
}
