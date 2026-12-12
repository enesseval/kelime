import Foundation
import GRDB

/// Which words the last stored puzzle grids used, so the next puzzle does not repeat them
/// (docs/V1_4_PLAN.md §9.1).
enum PuzzleMemory {
    static let rounds = 3
    /// Tries per grid while no word is given back (the generator's usual 40 is too few for a small pool).
    static let strictTries = 400
    /// Words given back per step, oldest grid first.
    static let releaseStep = 2

    /// Card ids of the last `rounds` stored grids older than `day`, newest grid first, each grid's
    /// words in its own order, a word once. `prefix` is the key up to the day (`daily-A1-`,
    /// `personal-`); the key ends with `-grid`. Grids of `day` itself and of later days (the
    /// learner moved the clock) are not "earlier".
    static func recent(prefix: String, before day: LocalDate, db: Database) throws -> [String] {
        let rows = try PuzzleProgress
            .filter(Column("puzzle_key").like(prefix + "%-grid"))
            .fetchAll(db)
        var dated: [(String, [String])] = []
        for row in rows {
            let date = String(row.puzzleKey.dropFirst(prefix.count).dropLast("-grid".count))
            guard date.count == 10, date < day.string,
                  let puzzle = try? JSONDecoder().decode(Crossword.self, from: Data(row.cells.utf8)) else { continue }
            dated.append((date, puzzle.entries.map(\.cardID)))
        }
        var seen = Set<String>()
        return dated.sorted { $0.0 > $1.0 }.prefix(rounds).flatMap(\.1).filter { seen.insert($0).inserted }
    }

    /// The steps of giving words back: 0 released (all stay out), then the oldest 2, 4... of the
    /// list (newest grid first, so the end of the list is the oldest grid), until none stay out.
    static func releaseSteps(_ memory: [String]) -> [Int] {
        Array(stride(from: 0, through: memory.count, by: releaseStep)) + (memory.count % releaseStep == 0 ? [] : [memory.count])
    }

    static func excluded(_ memory: [String], released: Int) -> Set<String> {
        Set(memory.dropLast(released))
    }
}
