import Foundation
import GRDB
import Testing
@testable import KelimeCore

/// docs/V1_4_PLAN.md §10: the Yenilikler screen.
struct WhatsNewTests {
    let today = LocalDate(year: 2026, month: 12, day: 26)

    func due(_ db: AppDatabase) throws -> Bool {
        try db.reader.read { try WhatsNew.isDue(db: $0, today: today, trialSummaryPending: false, otherScreenUp: false, openedByLink: false) }
    }

    func germanDatabase() throws -> AppDatabase {
        let db = try AppDatabase.inMemory()
        try db.writer.write { try ContentImporter.apply(LanguageFile(contentVersion: 1, freeCount: 100, cards: [TestSupport.germanCard(1)]), language: .german, in: $0) }
        return db
    }

    @Test func neverShowsWithoutGermanWords() throws {
        let db = try AppDatabase.inMemory()
        try db.writer.write { try Settings.set(.onboardingDone, true, in: $0) }
        #expect(try !due(db))
    }

    @Test func showsToAnUpdatingUserOnce() throws {
        let db = try germanDatabase()
        // Finished onboarding in 1.3.x: done, nothing recorded.
        try db.writer.write { try Settings.set(.onboardingDone, true, in: $0) }
        #expect(try due(db))
        try db.writer.write { try WhatsNew.markSeen(db: $0) }
        #expect(try db.reader.read { try Settings.string(.whatsNewSeen, in: $0) } == "1.5")
        #expect(try !due(db))
    }

    @Test func showsToSomeoneWhoSawTheLastOne() throws {
        let db = try germanDatabase()
        try db.writer.write {
            try Settings.set(.onboardingDone, true, in: $0)
            try Settings.set(.whatsNewSeen, "1.4.4", in: $0)
        }
        #expect(try due(db))
    }

    @Test func neverShowsOnANewInstall() throws {
        let db = try germanDatabase()
        // Before onboarding ends it is not due, and finishing it counts as seen.
        #expect(try !due(db))
        try db.writer.write { try OnboardingChoices(level: .a1).save(db: $0) }
        #expect(try !due(db))
    }

    @Test func waitsForTheTrialSummaryAndOtherScreensAndEndsAfterTheLastDay() {
        func due(trial: Bool = false, up: Bool = false, link: Bool = false, on: LocalDate? = nil) -> Bool {
            WhatsNew.isDue(onboardingDone: true, seen: nil, today: on ?? today, trialSummaryPending: trial, otherScreenUp: up, openedByLink: link)
        }
        #expect(!due(trial: true) && !due(up: true) && !due(link: true))
        #expect(due())
        #expect(due(on: LocalDate(year: 2027, month: 2, day: 28)))
        #expect(!due(on: LocalDate(year: 2027, month: 3, day: 1)))
    }

    @Test func germanTexts() throws {
        let page = try #require(WhatsNew.announcement([LanguageCount(language: .german, count: 575)]))
        #expect(page.title == "Almanca geldi")
        #expect(page.body == "Kilit ekranında artık Almanca kelimeler de görebilirsin. İlk 100 kelime ücretsiz.")
        #expect(page.open == "Almancaya bak" && page.later == "Sonra" && !page.opensSettings)
    }

    /// The year-end line stays with the campaign card and the paywall strip.
    @Test func campaignWelcomeLine() {
        let campaign = NewYearCampaign.parse(["campaign": "newyear", "ends": "2027-01-07T23:59:00+03:00", "lifetime_was": "699,99 TL"],
                                             now: try! Date("2026-12-26T09:00:00Z", strategy: .iso8601))!
        #expect(campaign.welcomeLine(price: "499,99 TL", discounted: true) == "Yılbaşı hediyesi: ömür boyu Pro 699,99 TL yerine 499,99 TL")
    }

    @Test func firstPageTextFollowsThePlantCount() {
        #expect(WhatsNew.page(0, plants: 62).title == "Artık bir bahçen var")
        #expect(WhatsNew.page(0, plants: 62).body == "Bugüne kadar çalıştığın 62 kelimenin her biri bir bitki oldu.")
        #expect(WhatsNew.page(0, plants: 1).body == "Bugüne kadar çalıştığın kelime ilk bitkin oldu.")
        #expect(WhatsNew.page(0, plants: 0).title == "Her kelime bir bitki")
        #expect(WhatsNew.page(0, plants: 0).body == "Çalıştığın kelimeler bahçende büyür. İlk tohumun için bir kelime çalışman yeter.")
        #expect(WhatsNew.page(1, plants: 5).title == "Susayan bitkini sula")
        #expect(WhatsNew.page(2, plants: 5).button == "Bahçeme git")
        #expect(WhatsNew.page(2, plants: 5).title == "Oyunlar da yenilendi")
    }
}
