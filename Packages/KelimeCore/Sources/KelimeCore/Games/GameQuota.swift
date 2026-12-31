import Foundation
import GRDB

/// The free game rounds (docs/V1_5_PLAN.md §11): Eşleştir, Kelime Avı, Cümle Kur and Boşluğu Doldur
/// share two rounds a day, in every language, for learners whose first version is 1.5 or later.
/// Pro is unlimited. Hızlı Tekrar and the puzzles never count.
public enum GameQuota {
    public static let freePerDay = 2

    /// The launch step: decides who is limited, then runs the one-time progress reset. The order
    /// matters: the reset wipes what shows that an install is an earlier version's.
    public static func prepare(trial: TrialStoreResult, devTools: Bool, db: Database) throws {
        if !devTools { try Settings.set(.gameLimitDev, nil as String?, in: db) }
        try decide(trial: trial, db: db)
        try ProgressReset.resetIfNeeded(db: db)
    }

    /// Decides once, at the first launch of 1.5, whether the limit applies to this install, and
    /// keeps the answer. Comes before onboarding and anything that writes a trial record.
    ///
    /// Unlimited for good: an install that finished onboarding, bought or has any progress (an update),
    /// and a device with a trial record of an earlier version (a reinstall). A record 1.5 wrote
    /// itself (`noTrial`) is not one of those unless it was marked unlimited. With the record
    /// unreadable nothing is stored and no limit applies.
    public static func decide(trial: TrialStoreResult, db: Database) throws {
        guard try Settings.string(.gameLimit, in: db) == nil else { return }
        if try hasUsedTheApp(db: db) { return try Settings.set(.gameLimit, false, in: db) }
        switch trial {
        case .unavailable: return
        case .absent: try Settings.set(.gameLimit, true, in: db)
        case .found(let trial):
            try Settings.set(.gameLimit, trial.noTrial == true && trial.gamesUnlimited != true, in: db)
        }
    }

    private static func hasUsedTheApp(db: Database) throws -> Bool {
        for key in [SettingKey.onboardingDone, .isPro, .isPurchased] where try Settings.bool(key, in: db) { return true }
        if try Settings.int(.trialEnd, in: db) != nil { return true }
        for table in ["card_state", "review_log", "puzzle_progress", "game_result", "user_list", "streak_day"]
        where try Row.fetchOne(db, sql: "SELECT 1 FROM \(table) LIMIT 1") != nil {
            return true
        }
        return false
    }

    /// This install is under the limit (Pro aside). Undecided is not limited.
    public static func isLimited(db: Database) throws -> Bool {
        let decided = try Settings.bool(.gameLimit, in: db)
        let developer = try Settings.bool(.gameLimitDev, in: db)
        return decided || developer
    }

    /// Rounds finished on `today`. A clock set back stays on the latest day counted, so it
    /// gives no new rounds.
    public static func used(today: LocalDate, db: Database) throws -> Int {
        guard let day = try Settings.date(.gameRoundsDay, in: db), day >= today else { return 0 }
        return try Settings.int(.gameRounds, in: db) ?? 0
    }

    /// Rounds still free today; nil without a limit (Pro, or an earlier version's user).
    public static func left(today: LocalDate, isPro: Bool, db: Database) throws -> Int? {
        guard !isPro, try isLimited(db: db) else { return nil }
        return max(0, freePerDay - (try used(today: today, db: db)))
    }

    /// A round has finished. Pro's rounds count too, so Pro ending the same day adds none. True
    /// when a free learner has just used up today's last one (`game.limitReached`).
    @discardableResult
    public static func finishRound(today: LocalDate, isPro: Bool, db: Database) throws -> Bool {
        let used = try used(today: today, db: db)
        if used == 0 { try Settings.set(.gameRoundsDay, today, in: db) }
        try Settings.set(.gameRounds, used + 1, in: db)
        return try !isPro && used + 1 == freePerDay && isLimited(db: db)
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
