import Foundation
import GRDB
import Testing
@testable import KelimeCore

/// docs/V1_4_PLAN.md §10: the Yenilikler screen.
struct WhatsNewTests {
    @Test func showsToAnUpdatingUserOnce() throws {
        let db = try AppDatabase.inMemory()
        // Finished onboarding in 1.3.x: done, nothing recorded.
        try db.writer.write { try Settings.set(.onboardingDone, true, in: $0) }
        #expect(try db.reader.read { try WhatsNew.isDue(db: $0, trialSummaryPending: false, otherScreenUp: false, openedByLink: false) })
        try db.writer.write { try WhatsNew.markSeen(db: $0) }
        #expect(try db.reader.read { try Settings.string(.whatsNewSeen, in: $0) } == "1.4.0")
        #expect(try !db.reader.read { try WhatsNew.isDue(db: $0, trialSummaryPending: false, otherScreenUp: false, openedByLink: false) })
    }

    @Test func neverShowsOnANewInstall() throws {
        let db = try AppDatabase.inMemory()
        // Before onboarding ends it is not due, and finishing it counts as seen.
        #expect(try !db.reader.read { try WhatsNew.isDue(db: $0, trialSummaryPending: false, otherScreenUp: false, openedByLink: false) })
        try db.writer.write { try OnboardingChoices(level: .a1).save(db: $0) }
        #expect(try !db.reader.read { try WhatsNew.isDue(db: $0, trialSummaryPending: false, otherScreenUp: false, openedByLink: false) })
    }

    @Test func waitsForTheTrialSummaryAndOtherScreens() {
        #expect(!WhatsNew.isDue(onboardingDone: true, seen: nil, trialSummaryPending: true, otherScreenUp: false, openedByLink: false))
        #expect(!WhatsNew.isDue(onboardingDone: true, seen: nil, trialSummaryPending: false, otherScreenUp: true, openedByLink: false))
        #expect(!WhatsNew.isDue(onboardingDone: true, seen: nil, trialSummaryPending: false, otherScreenUp: false, openedByLink: true))
        #expect(WhatsNew.isDue(onboardingDone: true, seen: nil, trialSummaryPending: false, otherScreenUp: false, openedByLink: false))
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
