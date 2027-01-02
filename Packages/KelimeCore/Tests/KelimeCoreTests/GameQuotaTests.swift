import Foundation
import GRDB
import Testing
@testable import KelimeCore

struct GameQuotaTests {
    func d(_ s: String) -> LocalDate { LocalDate(string: s)! }
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func newInstall() throws -> AppDatabase { try AppDatabase.inMemory() }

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

    @Test func anUpdateFrom144HasTwoRoundsToo() throws {
        let db = try database144()
        try db.writer.write { db in _ = try ProgressReset.resetIfNeeded(db: db) }
        #expect(try left(db) == 2)
        try finish(db)
        try finish(db)
        #expect(try left(db) == 0)
    }

    @Test func theOldDecisionIsIgnored() throws {
        // What a 1.5 test build stored for an updating user.
        let db = try database144()
        try db.writer.write { db in try Settings.set(key: "game_limit", "0", in: db) }
        #expect(try left(db) == 2)
    }

    @Test func aTrialRecordOfATestBuildStillDecodes() throws {
        var old = ReverseTrial(startedAt: now)
        old.noTrial = true
        var json = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(old)) as? [String: Any])
        json["gamesUnlimited"] = true
        let decoded = try JSONDecoder().decode(ReverseTrial.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(decoded == old)
    }

    @Test func resettingProgressKeepsTheDaysRounds() throws {
        let db = try newInstall()
        try finish(db)
        try finish(db)
        try db.writer.write { db in
            try ProgressReset.reset(db: db)
            _ = try ProgressReset.resetIfNeeded(db: db)
        }
        #expect(try left(db) == 0)
    }

    @Test func anInstallBelowTheResetIsStillReset() throws {
        let db = try database144()
        try db.writer.write { db in
            try Settings.set(.progressEpoch, nil as String?, in: db)
            #expect(try ProgressReset.resetIfNeeded(db: db))
        }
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
