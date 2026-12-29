import Foundation
import GRDB

/// The German puzzles (docs/V1_5_PLAN.md §8): made on the device from the words open to the
/// learner that are written with A-Z only, without their article; clues are the Turkish meanings.
/// Kept under their own keys, apart from the English ones.
public enum GermanPuzzle {
    static let dailyPrefix = "de-daily-"
    static let personalPrefix = "de-personal-"

    public static func key(day: LocalDate) -> String { dailyPrefix + day.string }

    public static func personalKey(day: LocalDate) -> String { personalPrefix + day.string }

    public static func usable(_ card: Card) -> Bool {
        card.isGerman && card.isSingleWord && (3...CrosswordGenerator.maxSize).contains(card.word.count)
    }

    private static func pool(db: Database) throws -> [Card] {
        let ids = try CardQueries.candidates(in: [.almanca], language: German.language, db: db).map(\.cardID)
        return try Card.fetchAll(db, keys: ids).filter(usable).sorted { $0.id < $1.id }
    }

    /// The kept grid for `day`, if one was made.
    public static func stored(day: LocalDate, db: Database) throws -> Crossword? {
        guard let row = try PuzzleProgress.fetchOne(db, key: key(day: day) + "-grid") else { return nil }
        return try? JSONDecoder().decode(Crossword.self, from: Data(row.cells.utf8))
    }

    /// That day's grid: the kept one, or a fresh one; nil when the words do not make a whole one.
    public static func daily(day: LocalDate, db: Database) throws -> Crossword? {
        if let kept = try stored(day: day, db: db) { return kept }
        return try make(prefix: dailyPrefix, id: "german-\(day.string)", day: day,
                        seed: UInt64(bitPattern: Int64(day.dayIndex)) &* 2654435761 &+ 7, db: db)
    }

    public static func personal(db: Database, clock: AppClock, seed: UInt64) throws -> Crossword? {
        try make(prefix: personalPrefix, id: "de-personal-\(clock.today.string)-\(seed)", day: clock.today, seed: seed, db: db)
    }

    /// Makes today's grid and keeps it while German is played. Runs with every widget refresh.
    public static func keepToday(clock: AppClock, db: Database) throws {
        guard try LearningLanguage.playCode(db: db) == German.language,
              try stored(day: clock.today, db: db) == nil,
              let puzzle = try daily(day: clock.today, db: db) else { return }
        let text = String(decoding: try JSONEncoder().encode(puzzle), as: UTF8.self)
        try PuzzleProgress(puzzleKey: key(day: clock.today) + "-grid", cells: text).insert(db)
    }

    private static func make(prefix: String, id: String, day: LocalDate, seed: UInt64, db: Database) throws -> Crossword? {
        let cards = try pool(db: db)
        let struggling = try WidgetTimelineBuilder.strugglingCards(db: db, limit: 200, language: German.language)
        let memory = try PuzzleMemory.recent(prefix: prefix, before: day, db: db)
        for released in PuzzleMemory.releaseSteps(memory) {
            let excluded = PuzzleMemory.excluded(memory, released: released)
            let open = Set(cards.map(\.id)).subtracting(excluded)
            let seeds = struggling.filter { open.contains($0.id) }.prefix(4)
            let seedIDs = Set(seeds.map(\.id))
            if let puzzle = CrosswordGenerator.generate(
                id: id,
                seeds: seeds.map(CrosswordGenerator.Word.init(card:)),
                fillers: cards.filter { open.contains($0.id) && !seedIDs.contains($0.id) }.map(CrosswordGenerator.Word.init(card:)),
                seed: seed,
                tries: PuzzleMemory.strictTries
            ) { return puzzle }
        }
        return nil
    }
}
