import Foundation
import GRDB
import Testing
@testable import KelimeCore

struct GameQuotaTests {
    func d(_ s: String) -> LocalDate { LocalDate(string: s)! }
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// A database after the first launch of 1.5 on a new install.
    func newInstall() throws -> AppDatabase {
        let db = try AppDatabase.inMemory()
        try db.writer.write { db in try GameQuota.prepare(trial: .absent, devTools: false, db: db) }
        return db
    }

    /// What 1.4.4 leaves behind: the reset already done, onboarding finished, a studied word.
    func database144() throws -> AppDatabase {
        let db = try AppDatabase.inMemory()
        try db.writer.write { db in
            try Settings.set(.progressEpoch, ProgressReset.epoch, in: db)
            try Settings.set(.onboardingDone, true, in: db)
            let card = TestSupport.card("reluctant")
            try card.insert(db)
            try LearningStore.record(.answered(correct: true), cardID: card.id, source: .quickReview, clock: .system, db: db)
        }
        return db
    }

    func left(_ db: AppDatabase, on day: String = "2026-12-31", isPro: Bool = false) throws -> Int? {
        try db.reader.read { db in try GameQuota.left(today: d(day), isPro: isPro, db: db) }
    }

    @discardableResult
    func finish(_ db: AppDatabase, on day: String = "2026-12-31", isPro: Bool = false) throws -> Bool {
        try db.writer.write { db in try GameQuota.finishRound(today: d(day), isPro: isPro, db: db) }
    }

    // MARK: Who is limited

    @Test func aNewInstallHasTwoRounds() throws {
        let db = try newInstall()
        #expect(try left(db) == 2)
        #expect(try !finish(db))
        #expect(try left(db) == 1)
        #expect(try finish(db))
        #expect(try left(db) == 0)
        // `game.limitReached` once: only the round that used up the day.
        #expect(try !finish(db))
        #expect(try left(db) == 0)
    }

    @Test func anUpdateFrom144StaysUnlimited() throws {
        let db = try database144()
        let old = ReverseTrial(startedAt: now)
        try db.writer.write { db in try GameQuota.prepare(trial: .found(old), devTools: false, db: db) }
        #expect(try left(db) == nil)
        #expect(try !finish(db))
        // Even without the trial record.
        let other = try database144()
        try other.writer.write { db in try GameQuota.prepare(trial: .absent, devTools: false, db: db) }
        #expect(try left(other) == nil)
    }

    @Test func theDecisionComesBeforeTheProgressReset() throws {
        // An install older than the reset: the reset wipes onboarding and progress.
        let db = try database144()
        try db.writer.write { db in
            try Settings.set(.progressEpoch, nil as String?, in: db)
            try GameQuota.prepare(trial: .absent, devTools: false, db: db)
        }
        try db.reader.read { db throws in
            #expect(try !Settings.bool(.onboardingDone, in: db))
            #expect(try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM card_state") == 0)
        }
        #expect(try left(db) == nil)
    }

    @Test func anyProgressCountsAsAnEarlierUser() throws {
        let rows = [
            "INSERT INTO streak_day (day, sources) VALUES ('2026-12-01', 'match')",
            "INSERT INTO game_result (game, played_at, played_on, score, total, seconds) VALUES ('match', '2026-12-01', '2026-12-01', 1, 1, 60)",
        ]
        for sql in rows {
            let db = try AppDatabase.inMemory()
            try db.writer.write { db in
                try db.execute(sql: sql)
                try GameQuota.decide(trial: .absent, db: db)
            }
            #expect(try left(db) == nil)
        }
    }

    @Test func aBuyerOrAStoredTrialIsAnEarlierUser() throws {
        for key in [SettingKey.isPro, .isPurchased, .trialEnd] {
            let db = try AppDatabase.inMemory()
            try db.writer.write { db in
                try Settings.set(key, "1", in: db)
                try GameQuota.decide(trial: .absent, db: db)
            }
            #expect(try left(db) == nil)
        }
    }

    @Test func aKeychainTrialOfAnEarlierVersionIsAnEarlierUser() throws {
        let db = try AppDatabase.inMemory()
        try db.writer.write { db in try GameQuota.decide(trial: .found(ReverseTrial(startedAt: now)), db: db) }
        #expect(try left(db) == nil)
    }

    @Test func theRecord15WroteItselfDoesNotMakeANewUserOld() throws {
        // First launch, then delete and install again: the Keychain has 1.5's own record.
        let store = MemoryTrialStore()
        _ = ReverseTrialManager(store: store, startsTrials: false).refresh(now: now, newInstall: true)
        #expect(store.trial?.noTrial == true)
        let db = try AppDatabase.inMemory()
        try db.writer.write { db in try GameQuota.decide(trial: store.load(), db: db) }
        #expect(try left(db) == 2)
    }

    @Test func anEarlierUserStaysUnlimitedAfterAReinstall() throws {
        // Updated from a version that wrote no record: 1.5 writes one and marks it.
        let store = MemoryTrialStore()
        _ = ReverseTrialManager(store: store, startsTrials: false).refresh(now: now, newInstall: false, gamesUnlimited: true)
        #expect(store.trial?.gamesUnlimited == true)
        let db = try AppDatabase.inMemory()
        try db.writer.write { db in try GameQuota.decide(trial: store.load(), db: db) }
        #expect(try left(db) == nil)
        // A record already there is marked too.
        var old = ReverseTrial(startedAt: now)
        old.noTrial = true
        let existing = MemoryTrialStore(old)
        _ = ReverseTrialManager(store: existing, startsTrials: false).refresh(now: now, gamesUnlimited: true)
        #expect(existing.trial?.gamesUnlimited == true)
    }

    @Test func theDecisionIsMadeOnce() throws {
        let db = try newInstall()
        try db.writer.write { db in
            try Settings.set(.onboardingDone, true, in: db)
            try GameQuota.decide(trial: .found(ReverseTrial(startedAt: now)), db: db)
        }
        #expect(try left(db) == 2)
    }

    @Test func anUnreadableRecordMeansNoLimit() throws {
        let db = try AppDatabase.inMemory()
        try db.writer.write { db in try GameQuota.decide(trial: .unavailable, db: db) }
        #expect(try left(db) == nil)
        try db.reader.read { db throws in #expect(try Settings.string(.gameLimit, in: db) == nil) }
    }

    @Test func resettingProgressKeepsTheDecisionAndTheDaysRounds() throws {
        let old = try database144()
        try old.writer.write { db in
            try GameQuota.prepare(trial: .absent, devTools: false, db: db)
            try ProgressReset.reset(db: db)
            try GameQuota.prepare(trial: .absent, devTools: false, db: db)
        }
        #expect(try left(old) == nil)

        let new = try newInstall()
        try finish(new)
        try finish(new)
        try new.writer.write { db in try ProgressReset.reset(db: db) }
        #expect(try left(new) == 0)
    }

    // MARK: Days

    @Test func theRoundsRenewTheNextDayAndNotWithTheClockSetBack() throws {
        let db = try newInstall()
        try finish(db)
        try finish(db)
        #expect(try left(db, on: "2027-01-01") == 2)
        try finish(db, on: "2027-01-01")
        #expect(try left(db, on: "2027-01-01") == 1)
        // Set back: the later day's count stays.
        #expect(try left(db, on: "2026-12-31") == 1)
        try finish(db, on: "2026-12-30")
        #expect(try left(db, on: "2026-12-30") == 0)
        #expect(try left(db, on: "2027-01-01") == 0)
        #expect(try left(db, on: "2027-01-02") == 2)
    }

    // MARK: Pro and what does not count

    @Test func proIsUnlimitedAndItsRoundsCount() throws {
        let db = try newInstall()
        #expect(try left(db, isPro: true) == nil)
        #expect(try !finish(db, isPro: true))
        #expect(try !finish(db, isPro: true))
        #expect(try left(db, isPro: true) == nil)
        // Pro ends the same day: no rounds are left over.
        #expect(try left(db) == 0)
        #expect(try left(db, on: "2027-01-01") == 2)
    }

    @Test func buyingProOpensTheGamesAgain() throws {
        let db = try newInstall()
        try finish(db)
        try finish(db)
        #expect(try left(db) == 0)
        #expect(try left(db, isPro: true) == nil)
    }

    @Test func quickReviewAndThePuzzleDoNotCount() throws {
        let db = try newInstall()
        try db.writer.write { db in
            try Streak.record(.quickReview, on: d("2026-12-31"), db: db)
            try Streak.record(.puzzle, on: d("2026-12-31"), db: db)
        }
        #expect(try left(db) == 2)
    }

    @Test func theDeveloperSwitchLimitsAndIsClearedInAStoreBuild() throws {
        let db = try database144()
        try db.writer.write { db in
            try GameQuota.prepare(trial: .absent, devTools: true, db: db)
            try Settings.set(.gameLimitDev, true, in: db)
            try GameQuota.prepare(trial: .absent, devTools: true, db: db)
        }
        #expect(try left(db) == 2)
        try db.writer.write { db in try GameQuota.prepare(trial: .absent, devTools: false, db: db) }
        #expect(try left(db) == nil)
    }

    // MARK: Texts

    @Test func texts() {
        #expect(GameQuota.line(left: 2) == "Bugün 2 ücretsiz oyunun var")
        #expect(GameQuota.line(left: 1) == "Bugün 1 ücretsiz oyunun kaldı")
        #expect(GameQuota.line(left: 0) == "Bugünkü 2 oyununu bitirdin, yarın yenilenir.")
        #expect(PaywallTrigger.games.headline() == "Oynamaya devam et")
        #expect(PaywallText.gamesSubtitle == "Ücretsizde günde 2 oyun var. Pro ile sınırsız oyna.")
        for learning in [LearningLanguage.en, LearningLanguage(stored: "de")] {
            for languages in [[], [LanguageCount(language: .german, count: 575)]] {
                let bullets = PaywallText.bullets(.games, languages: languages, learning: learning)
                #expect(bullets.first == "Sınırsız oyun")
                #expect(bullets.count <= 4)
            }
        }
        #expect(TrialSummary.freeKept(.en).contains("Sınırsız oyunlar"))
        #expect(TrialSummary.freeKept(.en, gamesLimited: true).contains("Günde 2 oyun"))
        #expect(!TrialSummary.freeKept(.en, gamesLimited: true).contains("Sınırsız oyunlar"))
    }
}
