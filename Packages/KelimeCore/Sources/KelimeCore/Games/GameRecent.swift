import Foundation
import GRDB

/// The cards shown in the last three rounds of Eşleştir, Cümle Kur and Boşluğu Doldur, so a new
/// round starts with other words (docs/V1_4_PLAN.md §9.1). Kelime Avı keeps its own
/// (`WordSearchRound`). A round is written as it opens and grows as cards are shown, so a round
/// left half-way counts and the memory survives a closed app.
public enum GameRecent {
    public enum Game: Sendable {
        case match, sentence, gapFill

        var key: SettingKey {
            switch self {
            case .match: .matchRecent
            case .sentence: .sentenceRecent
            case .gapFill: .gapFillRecent
            }
        }
    }

    public static let memoryRounds = 3

    /// Cards a round needs before the oldest round's cards are let back in.
    public static func needed(_ game: Game) -> Int {
        switch game {
        case .match: 15
        case .sentence: 8
        case .gapFill: 15
        }
    }
    static let maxPerRound = 80

    /// The last rounds' card ids, oldest first.
    public static func rounds(_ game: Game, db: Database) throws -> [[String]] {
        let text = try Settings.string(game.key, in: db) ?? ""
        guard !text.isEmpty else { return [] }
        return text.split(separator: ";", omittingEmptySubsequences: false).map { $0.split(separator: ",").map(String.init) }
    }

    private static func write(_ rounds: [[String]], _ game: Game, db: Database) throws {
        try Settings.set(game.key, rounds.map { $0.joined(separator: ",") }.joined(separator: ";"), in: db)
    }

    /// The pool for a new round: the cards the last three rounds showed stay out. When that leaves
    /// fewer than `needed` cards, the oldest round's cards come back first, then the next, until
    /// there are enough or nothing is left out.
    public static func cards(
        for game: Game,
        count: Int,
        needed: Int,
        singleWords: Bool = false,
        where isEligible: (Card) -> Bool = { _ in true },
        db: Database,
        today: LocalDate,
        using rng: inout some RandomNumberGenerator
    ) throws -> [Card] {
        let recent = try rounds(game, db: db)
        var pool: [Card] = []
        for released in 0...recent.count {
            let excluded = Set(recent.dropFirst(released).flatMap { $0 })
            pool = try GamePool.cards(count: count, singleWords: singleWords, excluding: excluded, where: isEligible, db: db, today: today, using: &rng)
            if pool.count >= needed { break }
        }
        return pool
    }

    /// Opens a round: it joins the memory (at most three rounds kept) and cards are added with `shown`.
    public static func begin(_ game: Game, db: Database) throws {
        // A round that showed nothing is not worth a place in the memory.
        let kept = try rounds(game, db: db).filter { !$0.isEmpty }
        try write(Array((kept + [[]]).suffix(memoryRounds)), game, db: db)
    }

    /// Adds cards to the round that is open (the last one).
    public static func shown(_ ids: [String], _ game: Game, db: Database) throws {
        var all = try rounds(game, db: db)
        if all.isEmpty { all = [[]] }
        var last = all.removeLast()
        for id in ids where !last.contains(id) && last.count < maxPerRound { last.append(id) }
        all.append(last)
        try write(all, game, db: db)
    }
}
