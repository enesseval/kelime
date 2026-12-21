import Foundation
import GRDB
import Testing
@testable import KelimeCore

struct GoalTests {
    @Test func readyToastNamesTheGoal() {
        #expect(GoalChoice.daily.readyToast == "Hazır! Bugün ekranın günlük İngilizce için ayarlandı.")
        #expect(GoalChoice.exam(.yds, date: nil).readyToast == "Hazır! Bugün ekranın YDS için ayarlandı.")
        #expect(GoalChoice.exam(.yokdil, date: nil).readyToast == "Hazır! Bugün ekranın YÖKDİL için ayarlandı.")
        #expect(GoalChoice.exam(.ielts, date: nil).readyToast == "Hazır! Bugün ekranın IELTS için ayarlandı.")
    }

    let istanbul = TimeZone(identifier: "Europe/Istanbul")!
    var clock: AppClock { .fixed(try! Date("2026-12-22T09:00:00Z", strategy: .iso8601), timeZone: istanbul) }

    func makeDatabase() throws -> AppDatabase {
        let db = try AppDatabase.inMemory()
        let file = try ContentImporter.decode(Data(contentsOf: TestSupport.bundledCardsURL))
        try db.writer.write { db in try ContentImporter.apply(file, in: db, progress: { _ in }) }
        return db
    }

    // 1
    @Test func ydsWritesTheExistingSettingsAndDailyClearsThem() throws {
        let db = try makeDatabase()
        try db.writer.write { db in
            try ExamGoal.apply(.exam(.yds, date: ExamGoal.ydsDate), db: db)
            #expect(try Settings.string(.exam, in: db) == "YDS")
            #expect(try Settings.date(.examDate, in: db)?.string == "2027-03-28")
            #expect(try ExamCountdown.load(db: db)?.exam == .yds)
            try Settings.set(.examCountdownOn, true, in: db)
            try ExamGoal.apply(.daily, db: db)
            #expect(try Settings.string(.exam, in: db) == nil)
            #expect(try Settings.date(.examDate, in: db) == nil)
            #expect(try !Settings.bool(.examCountdownOn, in: db))
            #expect(try ExamGoal.choice(db: db) == .daily)
        }
    }

    // 2
    @Test func yokdilWithoutDateTitlesTheList() throws {
        let db = try makeDatabase()
        try db.writer.write { db in
            try ExamGoal.apply(.exam(.yokdil, date: nil), db: db)
            #expect(try ExamGoal.choice(db: db) == .exam(.yokdil, date: nil))
            let card = try ExamGoal.card(db: db, clock: clock)
            #expect(card?.title == "YÖKDİL listesi")
            #expect(card?.daysLeft == nil && card?.plan == nil)
            #expect((card?.total ?? 0) > 0)
            #expect(card?.listLine == "Listede \(card!.total) kelime · öğrendiğin 0")
            try ExamGoal.apply(.exam(.ielts, date: LocalDate(year: 2026, month: 12, day: 30)), db: db)
            #expect(try ExamGoal.card(db: db, clock: clock)?.title == "IELTS'e 8 gün")
            try ExamGoal.apply(.exam(.yds, date: LocalDate(year: 2026, month: 12, day: 22)), db: db)
            #expect(try ExamGoal.card(db: db, clock: clock)?.title == "YDS bugün")
        }
    }

    // 3
    @Test func goalCardOnlyOnceForOldUsers() {
        #expect(GoalCardRule.shouldShow(onboardingDone: true, seen: false, examSet: false, sharePromptToday: false))
        #expect(!GoalCardRule.shouldShow(onboardingDone: true, seen: false, examSet: true, sharePromptToday: false))
        #expect(!GoalCardRule.shouldShow(onboardingDone: true, seen: true, examSet: false, sharePromptToday: false))
        #expect(!GoalCardRule.shouldShow(onboardingDone: false, seen: false, examSet: false, sharePromptToday: false))
        #expect(!GoalCardRule.shouldShow(onboardingDone: true, seen: false, examSet: false, sharePromptToday: true))
    }

    // 4 (the card is for everyone: it comes from the settings, not from Pro)
    @Test func cardDoesNotDependOnPro() throws {
        let db = try makeDatabase()
        try db.writer.write { db in
            try ExamGoal.apply(.exam(.yds, date: LocalDate(year: 2027, month: 3, day: 28)), db: db)
            let card = try ExamGoal.card(db: db, clock: clock)
            #expect(card != nil && card?.plan != nil)
        }
    }

    // 5
    @Test func goalReadsAsDailyAfterTheExamDay() throws {
        let db = try makeDatabase()
        try db.writer.write { db in
            try ExamGoal.apply(.exam(.yds, date: LocalDate(year: 2026, month: 12, day: 21)), db: db)
            #expect(try ExamGoal.choice(db: db, clock: clock) == .daily)
            #expect(try ExamGoal.card(db: db, clock: clock) == nil)
            // Not deleted.
            #expect(try Settings.string(.exam, in: db) == "YDS")
            try ExamGoal.apply(.exam(.yds, date: LocalDate(year: 2026, month: 12, day: 22)), db: db)
            #expect(try ExamGoal.choice(db: db, clock: clock) == .exam(.yds, date: LocalDate(year: 2026, month: 12, day: 22)))
        }
    }

    @Test func signalValues() {
        #expect(GoalChoice.daily.signalGoal == "daily" && GoalChoice.daily.signalDate == "none")
        #expect(GoalChoice.exam(.yokdil, date: nil).signalGoal == "yokdil")
        #expect(GoalChoice.exam(.ielts, date: ExamGoal.ydsDate).signalDate == "set")
    }

    // §5
    @Test func heardFromIsStoredAndAddedToTheListedSignals() {
        let defaults = UserDefaults(suiteName: "heard-\(UUID().uuidString)")!
        #expect(HeardFrom.load(defaults) == nil)
        HeardFrom.save(.instagram, defaults)
        #expect(HeardFrom.load(defaults) == "instagram")
        let purchase = HeardFrom.parameters(for: "Usage.purchase", ["kind": "paid"], value: HeardFrom.load(defaults))
        #expect(purchase == ["kind": "paid", "heardFrom": "instagram"])
        #expect(HeardFrom.parameters(for: "streak.day", [:], value: "instagram").isEmpty)
        #expect(HeardFrom.parameters(for: "goal.selected", [:], value: nil).isEmpty)
    }

    @Test func skipAndInviteValues() {
        let defaults = UserDefaults(suiteName: "heard-\(UUID().uuidString)")!
        HeardFrom.save(.skipped, defaults)
        #expect(HeardFrom.load(defaults) == "skipped")
        HeardFrom.save(.invite, defaults)
        #expect(HeardFrom.load(defaults) == "invite")
        #expect(HeardFrom.options.map(\.label) == ["Instagram", "TikTok", "App Store'da arama", "Arkadaşım önerdi", "Öğretmen ya da kurs", "YouTube", "Diğer"])
        #expect(HeardFrom.options.map(\.value.rawValue) == ["instagram", "tiktok", "store", "friend", "teacher", "youtube", "other"])
    }
}
