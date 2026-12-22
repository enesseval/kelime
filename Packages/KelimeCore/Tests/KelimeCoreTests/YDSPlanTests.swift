import Foundation
import GRDB
import Testing
@testable import KelimeCore

struct YDSPlanTests {
    let istanbul = TimeZone(identifier: "Europe/Istanbul")!
    func at(_ s: String) -> Date { try! Date(s, strategy: .iso8601) }
    func clock(_ s: String) -> AppClock { .fixed(at(s), timeZone: istanbul) }

    func makeDatabase() throws -> AppDatabase {
        let db = try AppDatabase.inMemory()
        let file = try ContentImporter.decode(Data(contentsOf: TestSupport.bundledCardsURL))
        try db.writer.write { db in try ContentImporter.apply(file, in: db, progress: { _ in }) }
        return db
    }

    // 1
    @Test func planIsOpenUntilTheExamEnds() {
        #expect(YDSPlan.isActive(entitled: true, now: at("2027-03-27T09:00:00Z")))
        #expect(!YDSPlan.isActive(entitled: true, now: at("2027-03-29T09:00:00Z")))
        #expect(!YDSPlan.isActive(entitled: false, now: at("2027-03-27T09:00:00Z")))
        // Offering metadata can move the end.
        #expect(YDSPlan.ends(fromMetadata: ["ends": "2027-04-10T23:59:00+03:00"]) == at("2027-04-10T20:59:00Z"))
        #expect(YDSPlan.ends(fromMetadata: nil) == nil)
    }

    // 2
    @Test func planOwnerGetsOnlyTheFourThings() throws {
        // Daily plan line and lock-screen countdown: YDS only, never another exam.
        #expect(YDSPlan.unlocksExamPlan(isPro: false, planActive: true, exam: .yds))
        #expect(!YDSPlan.unlocksExamPlan(isPro: false, planActive: true, exam: .yokdil))
        #expect(!YDSPlan.unlocksExamPlan(isPro: false, planActive: false, exam: .yds))
        #expect(YDSPlan.unlocksMistakes(isPro: false, planActive: true))
        #expect(!YDSPlan.unlocksMistakes(isPro: false, planActive: false))
        // The archive stays a Pro matter: the plan does not touch its free quota.
        #expect(ArchiveQuota.freePerWeek == 2)
        // Mini exam: plan with YDS goal, or Pro.
        #expect(ExamQuiz.available(isPro: false, planActive: true, goal: .yds))
        #expect(!ExamQuiz.available(isPro: false, planActive: true, goal: .ielts))
        #expect(ExamQuiz.available(isPro: true, planActive: false, goal: .ielts))
        #expect(!ExamQuiz.available(isPro: false, planActive: false, goal: .yds))
        // The Live Activity runs for a plan owner with a YDS date.
        let db = try makeDatabase()
        try db.writer.write { db in
            try ExamGoal.apply(.exam(.yds, date: LocalDate(year: 2027, month: 3, day: 28)), db: db)
            try Settings.set(.examCountdownOn, true, in: db)
            try Settings.set(.ydsPlan, true, in: db)
        }
        let c = clock("2027-02-01T09:00:00Z")
        #expect(try db.reader.read { try ExamCountdownLine.current(db: $0, clock: c, now: c.now) } != nil)
        try db.writer.write { db in try Settings.set(.ydsPlan, false, in: db) }
        #expect(try db.reader.read { try ExamCountdownLine.current(db: $0, clock: c, now: c.now) } == nil)
    }

    // 3
    @Test func proAndOtherGoalsDoNotSeeTheOffer() {
        let now = at("2027-02-01T09:00:00Z")
        #expect(YDSPlan.offerVisible(isPro: false, owned: false, goal: .yds, now: now))
        #expect(!YDSPlan.offerVisible(isPro: true, owned: false, goal: .yds, now: now))
        #expect(!YDSPlan.offerVisible(isPro: false, owned: true, goal: .yds, now: now))
        #expect(!YDSPlan.offerVisible(isPro: false, owned: false, goal: .yokdil, now: now))
        #expect(!YDSPlan.offerVisible(isPro: false, owned: false, goal: nil, now: now))
        #expect(!YDSPlan.offerVisible(isPro: false, owned: false, goal: .yds, now: at("2027-03-29T09:00:00Z")))
    }

    // 4
    @Test func miniExamKeepsTheFirstResultOfTheWeek() throws {
        let db = try makeDatabase()
        // 2026-12-21 is a Monday.
        try db.writer.write { db in
            try ExamQuiz.record(score: 10, total: 20, clock: clock("2026-12-23T09:00:00Z"), db: db)
            try ExamQuiz.record(score: 20, total: 20, clock: clock("2026-12-24T09:00:00Z"), db: db)
        }
        let today = LocalDate(year: 2026, month: 12, day: 25)
        #expect(try db.reader.read { try ExamQuiz.thisWeek(today: today, db: $0) } == 50)
        // Monday: a new week starts empty; last week is the earlier one.
        let monday = LocalDate(year: 2026, month: 12, day: 28)
        #expect(ExamQuiz.weekStart(of: LocalDate(year: 2026, month: 12, day: 27)) == LocalDate(year: 2026, month: 12, day: 21))
        #expect(ExamQuiz.weekStart(of: monday) == monday)
        #expect(try db.reader.read { try ExamQuiz.thisWeek(today: monday, db: $0) } == nil)
        // A skipped week in between: the most recent earlier solved week is still used.
        let later = LocalDate(year: 2027, month: 1, day: 12)
        #expect(try db.reader.read { try ExamQuiz.lastWeek(today: later, db: $0) } == 50)
        #expect(ExamQuiz.resultDelta(rate: 70, previous: 50) == "Geçen haftadan +20 puan")
        #expect(ExamQuiz.resultDelta(rate: 40, previous: 50) == "Geçen haftadan -10 puan")
        #expect(ExamQuiz.resultDelta(rate: 50, previous: 50) == "Geçen haftayla aynı")
        #expect(ExamQuiz.resultDelta(rate: 40, previous: nil) == "İlk denemen. Sonraki haftalar bununla karşılaştırılır.")
        #expect(ExamQuiz.doneLine(rate: 70, previous: 50) == "Bu hafta %70 · geçen hafta %50")
        #expect(ExamQuiz.doneLine(rate: 70, previous: nil) == "Bu hafta %70")
    }

    @Test func miniExamTakesTenLearnedAndTenUnseen() throws {
        let db = try makeDatabase()
        var rng = SystemRandomNumberGenerator()
        let all = try db.reader.read { db in
            try String.fetchAll(db, SQLRequest<String>("SELECT c.id FROM card c WHERE \(CardQueries.deckFilter([.yds])!) ORDER BY c.id"))
        }
        let learned = Set(all.prefix(40))
        try db.writer.write { db in
            for id in learned { try CardState(cardID: id, state: .learned).save(db) }
        }
        let ids = try db.reader.read { try ExamQuiz.pickCardIDs(deck: .yds, db: $0, using: &rng) }
        #expect(ids.count == 20)
        #expect(Set(ids).count == 20)
        #expect(ids.filter { learned.contains($0) }.count == 10)
        let questions = try db.reader.read { try ExamQuiz.makeQuestions(deck: .yds, db: $0, using: &rng) }
        #expect(questions.count == 20)
        #expect(questions.allSatisfy { $0.options.count == 4 && $0.options[$0.correctIndex] == $0.card.meaning })
        // A wrong exam answer enters Yanlışlarım.
        try db.writer.write { db in
            _ = try LearningStore.record(.answered(correct: false), cardID: all[100], source: .examQuiz, clock: clock("2026-12-23T09:00:00Z"), db: db)
        }
        #expect(try db.reader.read { try Mistakes.entries(db: $0).map(\.cardID) } == [all[100]])
    }

    // 5
    @Test func buyingMakesYDSTheGoalWithTheExamDate() throws {
        let db = try makeDatabase()
        try db.writer.write { db in
            try ExamGoal.apply(.exam(.ielts, date: nil), db: db)
            try ExamGoal.apply(YDSPlan.purchaseGoal, db: db)
        }
        let goal = try db.reader.read { try ExamGoal.current(db: $0, clock: clock("2027-01-05T09:00:00Z")) }
        #expect(goal?.exam == .yds)
        #expect(goal?.date == LocalDate(year: 2027, month: 3, day: 28))
    }

    // 6
    @Test func afterExamCardShowsOnceToAPlanOwnerWithoutPro() {
        let after = at("2027-03-29T09:00:00Z")
        #expect(YDSPlan.afterExamCardDue(owned: true, isPro: false, now: after, shown: false))
        #expect(!YDSPlan.afterExamCardDue(owned: true, isPro: false, now: after, shown: true))
        #expect(!YDSPlan.afterExamCardDue(owned: true, isPro: true, now: after, shown: false))
        #expect(!YDSPlan.afterExamCardDue(owned: false, isPro: false, now: after, shown: false))
        #expect(!YDSPlan.afterExamCardDue(owned: true, isPro: false, now: at("2027-03-27T09:00:00Z"), shown: false))
    }

    @Test func textsAndPrice() {
        #expect(YDSPlan.priceText(149) == "149 TL")
        #expect(YDSPlan.priceText(Decimal(string: "149.99")!) == "149,99 TL")
        #expect(YDSPlan.paywallLink(price: "149,99 TL") == "Yalnız YDS'ye mi hazırlanıyorsun? YDS planına bak · 149,99 TL")
        #expect(YDSPlan.paywallLink(price: "149 TL") == "Yalnız YDS'ye mi hazırlanıyorsun? YDS planına bak · 149 TL")
        #expect(YDSPlan.subtitle(daysLeft: 97) == "Sınava 97 gün var. Her gün ne çalışacağını senin için ayarlayalım.")
        #expect(YDSPlan.subtitle(daysLeft: 0) == "Sınav bugün.")
        #expect(YDSPlan.priceLine("149 TL") == "149 TL · tek seferlik · 28 Mart 2027'ye kadar")
        #expect(YDSPlan.afterExamText(learned: 312) == "YDS bitti; öğrendiğin 312 kelime seninle. Kilit ekranında her gün İngilizce için Pro'ya göz at.")
    }
}
