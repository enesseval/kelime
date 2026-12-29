import Foundation
import KelimeCore
import Observation

/// Bundled daily puzzles, loaded per level on demand.
enum PuzzleLibrary {
    private static let cache = Cache()

    private final class Cache: @unchecked Sendable {
        let lock = NSLock()
        var files: [CEFRLevel: [Crossword]] = [:]
    }

    static var availableLevels: [CEFRLevel] {
        CEFRLevel.allCases.filter { url(for: $0) != nil }
    }

    static func url(for level: CEFRLevel) -> URL? {
        Bundle.main.url(forResource: level.rawValue, withExtension: "json", subdirectory: "Content/puzzles")
    }

    static func puzzles(for level: CEFRLevel) -> [Crossword] {
        cache.lock.lock()
        defer { cache.lock.unlock() }
        if let cached = cache.files[level] { return cached }
        guard let url = url(for: level),
              let data = try? Data(contentsOf: url),
              let file = try? DailyPuzzle.decode(data)
        else { return [] }
        cache.files[level] = file.puzzles
        return file.puzzles
    }

    /// The daily puzzle for `day` at the user's level. A level with units gets its puzzle from
    /// the started units (`CoursePuzzle`, kept once made or opened); other levels use the
    /// bundled puzzles of their level, or the nearest level with puzzles.
    static func daily(for preferred: CEFRLevel, on day: LocalDate, db: Database) throws -> (level: CEFRLevel, puzzle: Crossword)? {
        if try Curriculum.levels(db: db).contains(preferred) {
            return try CoursePuzzle.daily(level: preferred, day: day, db: db).map { (preferred, $0) }
        }
        return bundled(for: preferred, on: day)
    }

    /// A day's puzzle of the language played: what the archive calls it and where its progress
    /// is kept. Nil when there is none, e.g. too few open words of a language for a whole grid.
    static func today(for preferred: CEFRLevel, on day: LocalDate, db: Database) throws -> (tag: String, key: String, puzzle: Crossword)? {
        if let language = try LanguagePuzzle.playing(db: db) {
            return try LanguagePuzzle.daily(language, day: day, db: db).map { (language.name, LanguagePuzzle.key(language, day: day), $0) }
        }
        return try daily(for: preferred, on: day, db: db).map { ($0.level.rawValue, DailyPuzzle.key(level: $0.level, day: day), $0.puzzle) }
    }

    static func bundled(for preferred: CEFRLevel, on day: LocalDate) -> (level: CEFRLevel, puzzle: Crossword)? {
        guard let level = DailyPuzzle.level(for: preferred, available: availableLevels),
              let puzzle = DailyPuzzle.pick(from: puzzles(for: level), on: day)
        else { return nil }
        return (level, puzzle)
    }
}

/// Today's puzzle state for the Bugün and Oyna cards.
struct DailyPuzzleInfo: Sendable {
    /// The level, or the language's name.
    var tag: String
    var solved: Int
    var total: Int
    var completed: Bool
    /// Letter cells (row * 8 + col on an 8-wide thumbnail) and whether their word is solved.
    var thumbnail: [Int: Bool]

    static func load(db: Database, clock: AppClock) throws -> DailyPuzzleInfo? {
        let prefs = try Preferences.load(db)
        guard let (tag, key, puzzle) = try PuzzleLibrary.today(for: prefs.level, on: clock.today, db: db) else { return nil }
        let saved = try PuzzleStore.load(key: key, puzzle: puzzle, db: db)
        return DailyPuzzleInfo(
            tag: tag,
            solved: saved.game.solvedCount,
            total: puzzle.entries.count,
            completed: saved.completedAt != nil,
            thumbnail: DailyPuzzleSummary.thumbnail(saved.game)
        )
    }
}

/// Which puzzle a session plays.
enum PuzzleSource: Hashable {
    case daily(LocalDate)
    case personal
}

/// A crossword being played: the game state, clues, timer and persistence.
@MainActor
@Observable
final class PuzzleModel {
    let source: PuzzleSource
    private(set) var key = ""
    private(set) var game: CrosswordGame?
    private(set) var clues: [String: String] = [:]
    /// The Turkish meaning of each entry, without the letter count (the clue bar shows it apart).
    private(set) var meanings: [String: String] = [:]
    private(set) var cards: [String: Card] = [:]
    private(set) var seconds = 0
    /// Paused from the header; the grid is hidden until play resumes.
    var isPaused = false
    /// On screen with the app in front; the clock runs only then.
    var isVisible = false
    /// Solved words at the last save that told the rest of the app (Bugün, Oyna, widgets).
    private var announcedSolved: Int?
    private(set) var completedAt: Date?
    private(set) var failed = false
    private(set) var isDaily = true

    private weak var app: AppModel?

    init(source: PuzzleSource) {
        self.source = source
    }

    var title: String { isDaily ? "Günün Bulmacası" : "Sana Özel Bulmaca" }

    func load(app: AppModel) async {
        self.app = app
        guard game == nil else { return }
        let clock = app.clock
        let source = source
        let result: (String, Crossword, PuzzleStore.Saved, [Card], Bool)? = await app.read { db in
            let prefs = try Preferences.load(db)
            let key: String
            let puzzle: Crossword
            switch source {
            case .daily(let day):
                guard let daily = try PuzzleLibrary.today(for: prefs.level, on: day, db: db) else { return nil }
                key = daily.key
                puzzle = daily.puzzle
            case .personal:
                key = try LanguagePuzzle.playing(db: db).map { LanguagePuzzle.personalKey($0, day: clock.today) }
                    ?? "personal-\(clock.today.string)"
                if let row = try PuzzleProgress.fetchOne(db, key: key + "-grid"),
                   let stored = try? JSONDecoder().decode(Crossword.self, from: Data(row.cells.utf8)) {
                    puzzle = stored
                } else {
                    let seed = UInt64(clock.today.dayIndex) &* 7919 &+ 17
                    guard let made = try PersonalPuzzle.make(db: db, clock: clock, seed: seed) else { return nil }
                    puzzle = made
                }
            }
            let saved = try PuzzleStore.load(key: key, puzzle: puzzle, db: db)
            let cards = try Card.fetchAll(db, keys: puzzle.entries.map(\.cardID))
            if case .daily = source { return (key, puzzle, saved, cards, true) }
            return (key, puzzle, saved, cards, false)
        } ?? nil

        guard let (key, puzzle, saved, cards, isDaily) = result else { failed = true; return }
        self.key = key
        self.isDaily = isDaily
        self.cards = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, $0) })
        clues = Dictionary(uniqueKeysWithValues: puzzle.entries.map { entry in
            (entry.id, DailyPuzzle.clue(meaning: self.cards[entry.cardID]?.meaning ?? "", length: entry.length))
        })
        meanings = Dictionary(uniqueKeysWithValues: puzzle.entries.map { ($0.id, self.cards[$0.cardID]?.meaning ?? "") })
        game = saved.game
        announcedSolved = saved.game.solvedCount
        seconds = saved.seconds
        completedAt = saved.completedAt
        // Generated grids (personal, and daily ones made from the units) are kept once opened.
        if !isDaily || puzzle.id.hasPrefix("course-") || puzzle.id.hasPrefix(LanguagePuzzle.idPrefix) { await storeGrid(puzzle) }
        // A save that already solves the grid but was never marked done (e.g. the app closed
        // on the last letter) finishes now instead of showing a full, unplayable grid.
        if saved.game.isComplete && completedAt == nil { afterChange() }
    }

    /// Clears this puzzle's progress and starts it over with an empty grid.
    func restart() async {
        guard let app, let database = app.database, let puzzle = game?.puzzle else { return }
        let key = key
        try? await database.writer.write { db in
            _ = try PuzzleProgress.deleteAll(db, keys: [key])
        }
        game = CrosswordGame(puzzle: puzzle)
        seconds = 0
        completedAt = nil
    }

    /// Generated puzzles are kept, so reopening shows the same grid.
    private func storeGrid(_ puzzle: Crossword) async {
        guard let app, let data = try? JSONEncoder().encode(puzzle) else { return }
        let key = key + "-grid"
        let text = String(decoding: data, as: UTF8.self)
        try? await app.database?.writer.write { db in
            if try PuzzleProgress.fetchOne(db, key: key) == nil {
                try PuzzleProgress(puzzleKey: key, cells: text).insert(db)
            }
        }
    }

    // MARK: - Play

    var isComplete: Bool { completedAt != nil }

    func tick() {
        guard !isComplete, !isPaused, isVisible, game != nil else { return }
        seconds += 1
        if seconds % 10 == 0 { Task { await save() } }
    }

    func type(_ letter: Character) {
        let solvedBefore = game?.solvedCount ?? 0
        game?.type(letter)
        // A finished puzzle gets its success tick in `afterChange`.
        if let game, !game.isComplete {
            if game.solvedCount > solvedBefore { Haptics.success() } else { Haptics.light() }
        }
        afterChange()
    }

    func deleteBackward() {
        game?.deleteBackward()
        afterChange()
    }

    func select(_ point: GridPoint) {
        game?.select(point)
    }

    func step(_ delta: Int) {
        game?.step(delta)
    }

    func focus(_ entry: CrosswordEntry) {
        game?.focus(entry)
    }

    func revealLetter() {
        guard let entry = game?.revealLetter() else { return }
        Task { await recordHint(entry) }
        afterChange()
    }

    func checkWord() {
        guard var g = game else { return }
        let entry = g.activeEntry
        let error = g.checkWord()
        game = g
        if error {
            Haptics.error()
            Task { await recordHint(entry) }
        }
        afterChange()
    }

    func revealWord() {
        guard let entry = game?.revealWord() else { return }
        Task { await recordHint(entry) }
        afterChange()
    }

    private func afterChange() {
        guard let game else { return }
        if game.isComplete && completedAt == nil {
            completedAt = AppClock.system.now
            Haptics.success()
            Task { await finish() }
        } else {
            let announce = game.solvedCount != announcedSolved
            Task { await save(announce: announce) }
        }
    }

    private func recordHint(_ entry: CrosswordEntry) async {
        guard let app else { return }
        let clock = app.clock
        await app.write(rebuildQueue: false) { db in
            try PuzzleStore.recordHint(for: entry, clock: clock, db: db)
        }
    }

    /// Stores the grid and time. `announce` also refreshes Bugün, Oyna and the widgets: on a
    /// newly solved word and when leaving the puzzle, not on every letter or clock tick.
    func save(announce: Bool = false) async {
        guard let app, let game, let database = app.database else { return }
        let key = key, seconds = seconds, completedAt = completedAt, isDaily = isDaily, source = source
        let summary = DailyPuzzleSummary(day: app.clock.today, game: game)
        let body: @Sendable (Database) throws -> Void = { db in
            try PuzzleStore.save(key: key, game: game, seconds: seconds, completedAt: completedAt, db: db)
            if isDaily, case .daily(let day) = source, day == summary.day {
                try summary.save(language: LanguagePuzzle.code(ofKey: key), db: db)
            }
        }
        if announce {
            let solvedMore = game.solvedCount > (announcedSolved ?? 0)
            announcedSolved = game.solvedCount
            await app.write(rebuildQueue: false, body)
            if solvedMore { await app.recordStudy(.puzzle, accuracy: game.isComplete ? 1 : nil, atResult: game.isComplete,
                                      puzzleTime: game.isComplete && isDaily && game.hintsUsed == 0 ? timeText : nil) }
        } else {
            try? await database.writer.write(body)
        }
    }

    private func finish() async {
        await save(announce: true)
        guard let app, let game else { return }
        let clock = app.clock
        await app.write(rebuildQueue: false) { db in
            try PuzzleStore.recordCompletion(game, clock: clock, db: db)
        }
    }

    // MARK: - Completion

    /// Words the user needed help with; they're now on the widget more often.
    var helpedWords: [Card] {
        guard let game else { return [] }
        return game.puzzle.orderedEntries.filter { game.helped.contains($0.id) }.compactMap { cards[$0.cardID] }
    }

    var timeText: String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}
