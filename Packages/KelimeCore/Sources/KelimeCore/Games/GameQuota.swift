import Foundation
import GRDB

/// The free game rounds (docs/V1_5_PLAN.md §11): Eşleştir, Kelime Avı, Cümle Kur and Boşluğu Doldur
/// share two rounds a day, in every language, for everyone without Pro, updates included. Pro is
/// unlimited. Hızlı Tekrar and the puzzles never count.
public enum GameQuota {
    public static let freePerDay = 2

    /// Rounds finished on `today`. A clock set back stays on the latest day counted, so it
    /// gives no new rounds.
    public static func used(today: LocalDate, db: Database) throws -> Int {
        guard let day = try Settings.date(.gameRoundsDay, in: db), day >= today else { return 0 }
        return try Settings.int(.gameRounds, in: db) ?? 0
    }

    /// Rounds still free today; nil with Pro.
    public static func left(today: LocalDate, isPro: Bool, db: Database) throws -> Int? {
        guard !isPro else { return nil }
        return max(0, freePerDay - (try used(today: today, db: db)))
    }

    /// A round has finished. Pro's rounds count too, so Pro ending the same day adds none. True
    /// when a free learner has just used up today's last one (`game.limitReached`).
    @discardableResult
    public static func finishRound(today: LocalDate, isPro: Bool, db: Database) throws -> Bool {
        let used = try used(today: today, db: db)
        if used == 0 { try Settings.set(.gameRoundsDay, today, in: db) }
        try Settings.set(.gameRounds, used + 1, in: db)
        return !isPro && used + 1 == freePerDay
    }

    /// Developer tools: today's rounds are forgotten.
    public static func devClearRounds(db: Database) throws {
        try Settings.set(.gameRoundsDay, nil as String?, in: db)
        try Settings.set(.gameRounds, nil as String?, in: db)
    }

    /// The line above the game cards, by the rounds left.
    public static func line(left: Int) -> String {
        switch left {
        case ...0: "Bugünkü \(freePerDay) oyununu bitirdin, yarın yenilenir."
        case freePerDay...: "Bugün \(left) ücretsiz oyunun var"
        default: "Bugün \(left) ücretsiz oyunun kaldı"
        }
    }
}
