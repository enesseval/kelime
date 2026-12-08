import Foundation
import Testing
import GRDB
@testable import KelimeCore

struct V14Tests {
    let today = LocalDate(year: 2026, month: 12, day: 10)

    // MARK: Garden

    func state(_ s: LearningState, streak: Int = 0, last: LocalDate? = nil) -> CardState {
        CardState(cardID: "x", state: s, correctStreak: streak, lastAnsweredOn: last)
    }

    @Test func stages() {
        #expect(Garden.stage(of: state(.new)) == nil)
        #expect(Garden.stage(of: state(.struggling, streak: 1)) == .seed)
        #expect(Garden.stage(of: state(.learned, streak: 1)) == .sprout)
        #expect(Garden.stage(of: state(.learned, streak: 2)) == .sapling)
        #expect(Garden.stage(of: state(.learned, streak: 3)) == .flower)
        #expect(Garden.stage(of: state(.learned, streak: 4)) == .tree)
        #expect(Garden.stage(of: state(.learned, streak: 5)) == .fruitTree)
        #expect(Garden.stage(of: state(.learned, streak: 9)) == .fruitTree)
    }

    @Test func thirstyOnlyWhenLearnedAndDue() {
        let last = today.adding(days: -3)
        #expect(Garden.isThirsty(state(.learned, streak: 1, last: last), on: today))
        #expect(!Garden.isThirsty(state(.learned, streak: 1, last: today.adding(days: -2)), on: today))
        #expect(!Garden.isThirsty(state(.struggling, streak: 0, last: last), on: today))
        #expect(!Garden.isThirsty(state(.learned, streak: 1, last: nil), on: today))
    }

    @Test func tints() {
        #expect(Garden.tint(level: .b2) == .b2)
        #expect(Garden.tint(level: nil) == .neutral)
        #expect(Garden.tint(cardID: "user-123", level: .a1) == .neutral)
        #expect(Garden.tint(cardID: "a1-001", level: .a1) == .a1)
    }

    @Test func variantIsStableAndSpread() {
        // Fixed values: a hash that changed between launches or releases would redraw the garden.
        #expect(Garden.variant(cardID: "a1-001") == Garden.variant(cardID: "a1-001"))
        let counts = (0..<300).reduce(into: [0, 0, 0]) { $0[Garden.variant(cardID: "card-\($1)")] += 1 }
        #expect(counts.allSatisfy { $0 > 60 })
        #expect(Garden.variant(cardID: "") == Int(UInt64(0xcbf2_9ce4_8422_2325) % 3))
    }

    @Test func sortOrder() {
        func plant(_ id: String, _ stage: PlantStage, thirsty: Bool = false, last: LocalDate? = nil) -> Plant {
            Plant(cardID: id, word: id, stage: stage, thirsty: thirsty, tint: .a1, variant: 0, lastAnsweredOn: last)
        }
        let plants = [
            plant("a", .tree, last: today),
            plant("b", .seed, thirsty: false, last: today),
            plant("c", .sprout, thirsty: true, last: today.adding(days: -9)),
            plant("d", .tree, last: today.adding(days: -1)),
            plant("e", .fruitTree, thirsty: true, last: today.adding(days: -9)),
        ]
        #expect(Garden.sorted(plants).map(\.cardID) == ["e", "c", "a", "d", "b"])
        #expect(Garden.thirstyIDs(Garden.sorted(plants)) == ["e", "c"])
        #expect(Garden.preview(plants).count == 5)
        #expect(Garden.preview(plants).first?.cardID == "e")
    }

    @Test func themesAreProExceptDay() {
        #expect(!Garden.Theme.day.isPro)
        #expect(Garden.Theme.night.isPro && Garden.Theme.autumn.isPro)
        #expect(Garden.effectiveTheme(.night, isPro: false) == .day)
        #expect(Garden.effectiveTheme(.autumn, isPro: true) == .autumn)
    }

    @Test func gardenFromDatabase() throws {
        let db = try AppDatabase.inMemory()
        let file = try ContentImporter.decode(Data(contentsOf: TestSupport.bundledCardsURL))
        try db.writer.write { db in
            try ContentImporter.apply(file, in: db, progress: { _ in })
            try CardState(cardID: "b1-avoid", state: .learned, correctStreak: 1, lastAnsweredOn: LocalDate(year: 2026, month: 12, day: 1)).insert(db)
            try CardState(cardID: "b1-quite", state: .struggling, lastAnsweredOn: LocalDate(year: 2026, month: 12, day: 9)).insert(db)
            try CardState(cardID: "b1-proud", state: .learned, correctStreak: 5, lastAnsweredOn: LocalDate(year: 2026, month: 12, day: 9)).insert(db)
            try CardState(cardID: "b1-nearly", state: .new, timesShown: 3).insert(db)
        }
        let plants = try db.reader.read { try Garden.plants(db: $0, today: today) }
        #expect(plants.map(\.cardID) == ["b1-avoid", "b1-proud", "b1-quite"])
        #expect(plants.first?.thirsty == true)
        #expect(plants.map(\.stage) == [.sprout, .fruitTree, .seed])
        #expect(plants.allSatisfy { $0.tint == .b1 })
        let counts = try db.reader.read { try Garden.thirstyCounts(db: $0, from: today, days: 3) }
        #expect(counts == [1, 1, 1])
    }

    @Test func waterRoundUsesGivenCards() throws {
        let db = try AppDatabase.inMemory()
        let file = try ContentImporter.decode(Data(contentsOf: TestSupport.bundledCardsURL))
        try db.writer.write { db in try ContentImporter.apply(file, in: db, progress: { _ in }) }
        var rng = SeededGenerator(seed: 3)
        let qs = try db.reader.read { try QuickReview.makeQuestions(cardIDs: ["b1-avoid", "b1-quite", "b1-proud"], db: $0, using: &rng) }
        #expect(qs.map(\.id) == ["b1-avoid", "b1-quite", "b1-proud"])
    }

    // MARK: Reminder

    @Test func reminderAskNumbers() {
        func ask(_ asks: Int, _ days: Int, last: Int? = nil, asked: Bool = false) -> Int? {
            ReminderAskRule.nextAsk(asks: asks, studyDays: days, lastAskStudyDays: last, permissionAsked: asked)
        }
        #expect(ask(0, 1) == 1)
        #expect(ask(0, 0) == nil)
        #expect(ask(1, 2, last: 1) == nil)
        #expect(ask(1, 3, last: 1) == 2)
        #expect(ask(2, 6, last: 3) == nil)
        #expect(ask(2, 7, last: 3) == 3)
        #expect(ask(3, 30, last: 7) == nil)
        #expect(ask(1, 8, last: 8) == nil)            // never twice on one study day
        #expect(ask(0, 1, asked: true) == nil)        // iOS already asked (a system denial)
    }

    @Test func thirstyReminderText() {
        let streak = StreakStatus(current: 0, longest: 0, atRisk: false, studiedToday: false, frozenDays: [], studiedDays: [])
        let items = ReminderPlan.items(streak: streak, todayStillAhead: true, thirsty: [3, 0, 12])
        #expect(items[0].body == "Bahçende 3 bitki susadı.")
        #expect(items[1].body == ReminderPlan.regularBody)
        #expect(items[2].body == "Bahçende 12 bitki susadı.")
        #expect(items[5].body == ReminderPlan.regularBody)
    }

    // MARK: Trial summary

    @Test func trialHeadlineAndPlantTile() {
        #expect(TrialSummary.headline(wordsStudied: 42) == "3 günde 42 kelime çalıştın.")
        #expect(TrialSummary.headline(wordsStudied: 0) == "Denemen bitti.")
        let with = TrialSummary.tiles(wordsStudied: 5, streakDays: 2, plants: 7, usage: [:], ownLists: 0, examPercent: nil)
        #expect(with.map(\.label) == ["Çalışılan kelime", "Gün seri", "Bahçendeki bitki"])
        #expect(with[2].value == "7")
        let without = TrialSummary.tiles(wordsStudied: 5, streakDays: 2, plants: 0, usage: [:], ownLists: 0, examPercent: nil)
        #expect(without.count == 2)
        #expect(TrialSummary.primaryTitle(trialEligible: true) == "7 gün ücretsiz dene")
        #expect(TrialSummary.primaryTitle(trialEligible: false) == "Yıllık Pro'ya geç")
        #expect(TrialSummary.priceLine(yearly: "₺599,99", perMonth: "₺50") == "Sonra yıllık ₺599,99 (ayda ₺50). İstediğin zaman iptal.")
    }

    // MARK: Signals

    @Test func signals() {
        #expect(UsageSignal.purchase(kind: .trial, product: "p", source: .garden).parameters == ["kind": "trial", "product": "p", "source": "garden"])
        #expect(UsageSignal.paywallMoment.parameters == ["moment": "studyDays"])
        #expect(UsageSignal.widgetInstalled(family: "systemSmall").parameters == ["family": "systemSmall"])
        #expect(UsageSignal.listImported(count: 1, matched: 1, custom: 0, source: "csv").parameters["source"] == "file")
        #expect(UsageSignal.listImported(source: "discover").parameters == ["source": "discover"])
        #expect(UsageSignal.gameStarted(.wordsearch).name == "game.wordsearch.started")
        #expect(UsageSignal.gameStarted(.gapfill).name == "game.gapfill.started")
        #expect(UsageSignal.paywallDismissed(source: .base, seconds: 4.6).parameters == ["source": "base", "seconds": "5"])
        #expect(UsageSignal.reminderAsk(ask: 2, result: "later").parameters == ["ask": "2", "result": "later"])
        #expect(UsageSignal.onboardingStep(2, name: "level").parameters == ["step": "2", "name": "level"])
        #expect(UsageSignal.placementSkipped(at: 0).parameters == ["at": "0"])
        #expect(UsageSignal.gardenWatered(count: 4).parameters == ["count": "4"])
        #expect(PaywallTrigger.garden.rawValue == "garden")
    }

    @Test func crashFrame() {
        let json = """
        {"callStacks":[{"threadAttributed":false,"callStackRootFrames":[{"binaryName":"libsystem","offsetIntoBinaryTextSegment":1}]},
        {"threadAttributed":true,"callStackRootFrames":[{"binaryName":"dyld","offsetIntoBinaryTextSegment":5,"subFrames":[
        {"binaryName":"UIKitCore","offsetIntoBinaryTextSegment":9,"subFrames":[{"binaryName":"Kelime","offsetIntoBinaryTextSegment":255,"subFrames":[]}]}]}]}]}
        """
        #expect(CrashReport.firstAppFrame(treeJSON: Data(json.utf8), appBinary: "Kelime") == "Kelime+0xff")
        #expect(CrashReport.firstAppFrame(treeJSON: Data(json.utf8), appBinary: "Nope") == "unknown")
        #expect(CrashReport.firstAppFrame(treeJSON: Data("x".utf8), appBinary: "Kelime") == "unknown")
        #expect(CrashReport.exceptionName(type: 1, signal: 11) == "EXC_BAD_ACCESS (SIGSEGV)")
        #expect(CrashReport.exceptionName(type: nil, signal: nil) == "EXC_UNKNOWN")
    }

    @Test func reviewAskMoments() {
        #expect(ReviewAskRule.studyDays == 2)
        #expect(ReviewAskRule.isStreakMoment(days: 3) && ReviewAskRule.isStreakMoment(days: 7))
        #expect(!ReviewAskRule.isStreakMoment(days: 4))
    }
}
