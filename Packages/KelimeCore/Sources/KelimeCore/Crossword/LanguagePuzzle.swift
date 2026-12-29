import Foundation
import GRDB

/// The puzzles of a language beyond English (docs/V1_5_PLAN.md §8, §9): made on the device from
/// the words open to the learner that are written with A-Z only, without their article; clues are
/// the Turkish meanings. Each language keeps its grids under its own keys, apart from English.
public enum LanguagePuzzle {
    static func dailyPrefix(_ code: String) -> String { "\(code)-daily-" }
    static func personalPrefix(_ code: String) -> String { "\(code)-personal-" }
    /// Grid ids of these puzzles start with this.
    public static let idPrefix = "lang-"

    public static func key(_ language: Language, day: LocalDate) -> String { dailyPrefix(language.code) + day.string }

    public static func personalKey(_ language: Language, day: LocalDate) -> String { personalPrefix(language.code) + day.string }

    /// The language a puzzle key belongs to.
    public static func code(ofKey key: String) -> String {
        Languages.extras.first { key.hasPrefix(dailyPrefix($0.code)) || key.hasPrefix(personalPrefix($0.code)) }?.code
            ?? Language.english.code
    }

    /// The language the games are played in, when it is not English.
    public static func playing(db: Database) throws -> Language? {
        let code = try LearningLanguage.playCode(db: db)
        return Languages.extras.first { $0.code == code }
    }

    public static func usable(_ card: Card) -> Bool {
        !card.isEnglish && card.isSingleWord && (3...CrosswordGenerator.maxSize).contains(card.word.count)
    }

    private static func pool(_ language: Language, db: Database) throws -> [Card] {
        guard language.hasPuzzle else { return [] }
        let ids = try CardQueries.candidates(in: [.language(language)], language: language.code, db: db).map(\.cardID)
        return try Card.fetchAll(db, keys: ids).filter(usable).sorted { $0.id < $1.id }
    }

    /// The kept grid for `day`, if one was made.
    public static func stored(_ language: Language, day: LocalDate, db: Database) throws -> Crossword? {
        guard let row = try PuzzleProgress.fetchOne(db, key: key(language, day: day) + "-grid") else { return nil }
        return try? JSONDecoder().decode(Crossword.self, from: Data(row.cells.utf8))
    }

    /// That day's grid: the kept one, or a fresh one; nil when the words do not make a whole one.
    public static func daily(_ language: Language, day: LocalDate, db: Database) throws -> Crossword? {
        if let kept = try stored(language, day: day, db: db) { return kept }
        return try make(language, prefix: dailyPrefix(language.code), id: "\(idPrefix)\(language.code)-\(day.string)", day: day,
                        seed: UInt64(bitPattern: Int64(day.dayIndex)) &* 2654435761 &+ 7, db: db)
    }

    public static func personal(_ language: Language, db: Database, clock: AppClock, seed: UInt64) throws -> Crossword? {
        try make(language, prefix: personalPrefix(language.code),
                 id: "\(idPrefix)\(personalPrefix(language.code))\(clock.today.string)-\(seed)", day: clock.today, seed: seed, db: db)
    }

    /// Makes today's grid and keeps it while the language is played. Runs with every widget refresh.
    public static func keepToday(clock: AppClock, db: Database) throws {
        guard let language = try playing(db: db),
              try stored(language, day: clock.today, db: db) == nil,
              let puzzle = try daily(language, day: clock.today, db: db) else { return }
        let text = String(decoding: try JSONEncoder().encode(puzzle), as: UTF8.self)
        try PuzzleProgress(puzzleKey: key(language, day: clock.today) + "-grid", cells: text).insert(db)
    }

    private static func make(_ language: Language, prefix: String, id: String, day: LocalDate, seed: UInt64, db: Database) throws -> Crossword? {
        let cards = try pool(language, db: db)
        let struggling = try WidgetTimelineBuilder.strugglingCards(db: db, limit: 200, language: language.code)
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
