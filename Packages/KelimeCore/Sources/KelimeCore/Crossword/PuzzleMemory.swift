import Foundation
import GRDB

/// Which words the last stored puzzle grids used, so the next puzzle does not repeat them
/// (docs/V1_4_PLAN.md §9.1).
enum PuzzleMemory {
    static let rounds = 3

    /// Card ids of the last `rounds` stored grids older than `day`, newest first. `prefix` is the
    /// key up to the day (`daily-A1-`, `personal-`); the key ends with `-grid`. Grids of `day`
    /// itself and of later days (the learner moved the clock) are not "earlier".
    static func recent(prefix: String, before day: LocalDate, db: Database) throws -> [Set<String>] {
        let rows = try PuzzleProgress
            .filter(Column("puzzle_key").like(prefix + "%-grid"))
            .fetchAll(db)
        var dated: [(String, Set<String>)] = []
        for row in rows {
            let key = row.puzzleKey
            let date = String(key.dropFirst(prefix.count).dropLast("-grid".count))
            guard date.count == 10, date < day.string,
                  let puzzle = try? JSONDecoder().decode(Crossword.self, from: Data(row.cells.utf8)) else { continue }
            dated.append((date, Set(puzzle.entries.map(\.cardID))))
        }
        return dated.sorted { $0.0 > $1.0 }.prefix(rounds).map(\.1)
    }

    /// Ids to leave out when the `released` oldest grids are let back in.
    static func excluded(_ memory: [Set<String>], released: Int) -> Set<String> {
        memory.dropLast(released).reduce(into: Set<String>()) { $0.formUnion($1) }
    }
}
