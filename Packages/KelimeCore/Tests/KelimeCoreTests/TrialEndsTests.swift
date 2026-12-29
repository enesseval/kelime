import Foundation
import GRDB
import Testing
@testable import KelimeCore

/// docs/V1_5_PLAN.md §10: no trial for new installs, the third day's offer, seen words stay open.
struct TrialEndsTests {
    let t0 = Date(timeIntervalSince1970: 1_800_000_000)
    let hour: TimeInterval = 3600

    @Test func aNewInstallHasNoTrialAndIsOfferedProOnceOnTheThirdDay() {
        let store = MemoryTrialStore()
        let manager = ReverseTrialManager(store: store, startsTrials: false)
        let first = manager.refresh(now: t0)
        #expect(!first.isActive && !first.justStarted && !first.justEnded && !first.summaryDue)
        #expect(first.trial?.proUntil == nil && first.daysLeft == 0)
        #expect(!manager.refresh(now: t0 + 71 * hour).summaryDue)
        let third = manager.refresh(now: t0 + 73 * hour)
        #expect(third.summaryDue && !third.isActive && !third.justEnded)
        manager.markSummaryShown()
        #expect(!manager.refresh(now: t0 + 100 * hour).summaryDue)
        // A reinstall finds the record: no new window.
        #expect(!ReverseTrialManager(store: store, startsTrials: false).refresh(now: t0 + 200 * hour).summaryDue)
    }

    @Test func someoneAlreadyUsingTheAppWithoutARecordGetsNeither() {
        let manager = ReverseTrialManager(store: MemoryTrialStore(), startsTrials: false)
        #expect(!manager.refresh(now: t0, newInstall: false).isActive)
        #expect(!manager.refresh(now: t0 + 90 * hour).summaryDue)
    }

    @Test func aRunningTrialFromBeforeIsFinishedAndEndsOnTheSamePage() {
        let store = MemoryTrialStore(ReverseTrial(startedAt: t0))
        let manager = ReverseTrialManager(store: store, startsTrials: false)
        let running = manager.refresh(now: t0 + 10 * hour, newInstall: false)
        #expect(running.isActive && running.trial?.proUntil == t0 + 72 * hour)
        let ended = manager.refresh(now: t0 + 73 * hour)
        #expect(!ended.isActive && ended.justEnded && ended.summaryDue)
    }

    @Test func onlyWordsOfTheFirstThreeDaysCount() throws {
        let db = try AppDatabase.inMemory()
        try db.writer.write { db in
            try TestSupport.card("apple", level: .b1, pos: .noun, tr: ["elma"]).insert(db)
            try TestSupport.card("pear", level: .b1, pos: .noun, tr: ["armut"]).insert(db)
            for (card, at) in [("b1-apple", t0 + hour), ("b1-apple", t0 + 2 * hour), ("b1-pear", t0 + 80 * hour)] {
                try db.execute(sql: "INSERT INTO review_log (card_id, answered_on, answered_at, source, correct) VALUES (?, '2027-01-01', ?, 'quickReview', 1)",
                               arguments: [card, at])
            }
            #expect(try TrialSummary.studiedWords(before: t0 + 72 * hour, db: db) == 1)
        }
    }

    @Test func wordsSeenStayOpenAndAreNotCountedAsLocked() async throws {
        let db = try AppDatabase.inMemory()
        let cards = (0..<6).map { TestSupport.germanCard($0) }
        try await ContentImporter.importLanguage(.german, try TestSupport.germanJSON(freeCount: 2, cards), into: db)
        try await db.writer.write { db in
            try LearningLanguage.set(LearningLanguage(["de"]), db: db)
            // Seen while Pro was on: two free words and one past them.
            for index in [0, 1, 4] {
                try CardState(cardID: cards[index].id, state: .struggling, lastAnsweredOn: LocalDate(year: 2027, month: 1, day: 1)).insert(db)
            }
            let items = try LanguageDeck.topics(.german, db: db).flatMap(\.items)
            #expect(items.map(\.locked) == [false, false, true, true, false, true])
            #expect(try LanguageDeck.limitCard(.german, db: db) == 3)
            let open = Set(try CardQueries.candidates(in: [.language(.german)], db: db).map(\.cardID))
            #expect(open == [cards[0].id, cards[1].id, cards[4].id])
        }
    }

    /// With no free days in the store, no screen speaks of a trial or of trying free.
    @Test func withoutAnOfferNothingSaysTrial() {
        #expect(YearlyIntroKind.from(eligible: true, freeTrial: false, paidUpFront: nil) == .none)
        #expect(YearlyIntroKind.from(eligible: false, freeTrial: true, paidUpFront: nil) == .none)
        #expect(YearlyIntroKind.from(eligible: true, freeTrial: true, paidUpFront: nil) == .trial)
        let one = [LanguageCount(language: .german, count: 575)]
        let two = one + [LanguageCount(language: MultiLanguageTests.fakes[0], count: 500)]
        var texts: [String] = []
        for trigger in PaywallTrigger.allCases {
            texts.append(trigger.headline())
            for languages in [[], one, two] {
                for learning in [LearningLanguage.en, LearningLanguage(["de"])] {
                    texts.append(PaywallText.headline(trigger, languages: languages))
                    texts.append(PaywallText.reason(trigger, languages: languages, learning: learning) ?? "")
                    texts += PaywallText.bullets(trigger, languages: languages, learning: learning)
                    texts += TrialSummary.proUnlocks(learning, languages: languages)
                    texts += TrialSummary.freeKept(learning)
                }
            }
        }
        for plan in PaywallText.Plan.allCases { texts.append(PaywallText.billing(plan, price: "₺1", intro: .none)) }
        texts += [PaywallText.day3Subtitle, TrialSummary.headline(wordsStudied: 4), TrialSummary.freeTitle, TrialSummary.proTitle,
                  TrialSummary.primaryTitle(offer: false), TrialSummary.priceLine(offer: false, yearly: "₺1", perMonth: "₺1"),
                  TrialSummary.otherPlans, TrialSummary.continueFree]
        for languages in [one, two] {
            if let page = WhatsNew.announcement(languages) { texts += [page.title, page.body, page.open, page.later] }
        }
        for banned in ["deneme", "Deneme", "ücretsiz dene", "kapandı"] {
            #expect(texts.filter { $0.contains(banned) } == [], "\(banned)")
        }
    }
}
