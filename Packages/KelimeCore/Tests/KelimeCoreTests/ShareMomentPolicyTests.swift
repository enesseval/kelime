import Foundation
import Testing
@testable import KelimeCore

struct ShareMomentPolicyTests {
    let install = LocalDate(year: 2026, month: 12, day: 1)
    func day(_ n: Int) -> LocalDate { install.adding(days: n) }
    func ctx(_ n: Int, paywall: Bool = false, rating: Bool = false, enabled: Bool = true, onboarding: Bool = false) -> ShareMomentPolicy.Context {
        .init(today: day(n), installDay: install, inOnboarding: onboarding, enabled: enabled,
              paywallShownToday: paywall, ratingShownToday: rating)
    }
    func round(_ n: Int = 10) -> ShareMomentFacts { ShareMomentFacts(roundWords: n) }

    // 1
    @Test func quietOnInstallDayAndNext() {
        var state = ShareMomentState()
        let facts = ShareMomentFacts(streakDays: 3)
        #expect(ShareMomentPolicy.evaluate(facts, context: ctx(0), state: &state) == nil)
        #expect(ShareMomentPolicy.evaluate(facts, context: ctx(1), state: &state) == nil)
        #expect(ShareMomentPolicy.evaluate(facts, context: ctx(2), state: &state)?.moment == .streak)
    }

    @Test func noneInOnboarding() {
        var state = ShareMomentState()
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(streakDays: 3), context: ctx(5, onboarding: true), state: &state) == nil)
    }

    // 2
    @Test func oneADayAndThreeAWeek() {
        var state = ShareMomentState()
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(streakDays: 3), context: ctx(3), state: &state) != nil)
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(streakDays: 7), context: ctx(3), state: &state) == nil)
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(streakDays: 14), context: ctx(4), state: &state) != nil)
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(streakDays: 30), context: ctx(5), state: &state) != nil)
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(streakDays: 50), context: ctx(6), state: &state) == nil)
        // The first prompt (day 3) left the 7-day window on day 10.
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(streakDays: 100), context: ctx(10), state: &state) != nil)
    }

    // 3
    @Test func notOnAPaywallOrRatingDay() {
        var state = ShareMomentState()
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(streakDays: 3), context: ctx(3, paywall: true), state: &state) == nil)
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(streakDays: 7), context: ctx(4, rating: true), state: &state) == nil)
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(streakDays: 14), context: ctx(5), state: &state) != nil)
    }

    @Test func promptDaySuppressesMomentPaywallAndRating() {
        var state = ShareMomentState()
        #expect(!state.promptedToday(day(3)))
        _ = ShareMomentPolicy.evaluate(ShareMomentFacts(streakDays: 3), context: ctx(3), state: &state)
        #expect(state.promptedToday(day(3)))
        #expect(!state.promptedToday(day(4)))
    }

    // 4
    @Test func threeDismissalsSilenceThroughDeclineDayPlusFourteen() {
        var state = ShareMomentState()
        for n in 3...5 {
            #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(streakDays: [3, 7, 14][n - 3]), context: ctx(n), state: &state) != nil)
            ShareMomentPolicy.noteDismissed(&state, today: day(n))
        }
        #expect(state.dismissals == 3)
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(streakDays: 30), context: ctx(6), state: &state) == nil)
        #expect(ShareMomentPolicy.evaluate(round(), context: ctx(19), state: &state) == nil)
        #expect(ShareMomentPolicy.evaluate(round(), context: ctx(20), state: &state)?.moment == .round)
        ShareMomentPolicy.noteCompleted(&state)
        #expect(state.dismissals == 0)
    }

    // 5
    @Test func streakBeatsWordsAndWordsAreNotAskedAgain() {
        var state = ShareMomentState()
        let both = ShareMomentFacts(streakDays: 7, totalLearned: 100)
        #expect(ShareMomentPolicy.evaluate(both, context: ctx(3), state: &state)?.moment == .streak)
        let words = ShareMomentFacts(totalLearned: 100)
        #expect(ShareMomentPolicy.evaluate(words, context: ctx(5), state: &state) == nil)
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(totalLearned: 250), context: ctx(6), state: &state)?.number == 250)
    }

    @Test func priorityOrder() {
        var state = ShareMomentState()
        let facts = ShareMomentFacts(
            list: ("l", "Seyahat", 12, 12), exam: ("YDS", 50), totalLearned: 50, roundWords: 10)
        #expect(ShareMomentPolicy.evaluate(facts, context: ctx(3), state: &state)?.moment == .listDone)
        #expect(ShareMomentPolicy.evaluate(facts, context: ctx(4), state: &state)?.moment == .round)
    }

    @Test func listNeedsTenWordsAllLearnedOncePerList() {
        var state = ShareMomentState()
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(list: ("l", "A", 9, 9)), context: ctx(3), state: &state) == nil)
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(list: ("l", "A", 10, 9)), context: ctx(3), state: &state) == nil)
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(list: ("l", "A", 10, 10)), context: ctx(3), state: &state)?.number == 10)
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(list: ("l", "A", 10, 10)), context: ctx(5), state: &state) == nil)
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(list: ("m", "B", 10, 10)), context: ctx(6), state: &state)?.name == "B")
    }

    @Test func weeklyNeedsThreeDaysAndTenWords() {
        var state = ShareMomentState()
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(weekly: (2, 20)), context: ctx(3), state: &state) == nil)
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(weekly: (3, 9)), context: ctx(3), state: &state) == nil)
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(weekly: (3, 10)), context: ctx(3), state: &state)?.moment == .weekly)
    }

    @Test func roundNeedsTenWords() {
        var state = ShareMomentState()
        #expect(ShareMomentPolicy.evaluate(round(9), context: ctx(3), state: &state) == nil)
        #expect(ShareMomentPolicy.evaluate(round(10), context: ctx(3), state: &state)?.moment == .round)
    }

    // 6
    @Test func repeatingKindOncePerSevenDays() {
        var state = ShareMomentState()
        #expect(ShareMomentPolicy.evaluate(round(), context: ctx(3), state: &state) != nil)
        #expect(ShareMomentPolicy.evaluate(round(), context: ctx(9), state: &state) == nil)
        #expect(ShareMomentPolicy.evaluate(round(), context: ctx(10), state: &state) != nil)
    }

    // 7
    @Test func settingOffMeansNone() {
        var state = ShareMomentState()
        #expect(ShareMomentPolicy.evaluate(ShareMomentFacts(streakDays: 3, roundWords: 10), context: ctx(5, enabled: false), state: &state) == nil)
        #expect(state == ShareMomentState())
    }

    // 8
    @Test func linkAndTexts() {
        #expect(ShareLinkBuilder.link(source: "streak") == "https://enesseval.github.io/kelime/indir.html?k=streak&p=ios")
        #expect(ShareLinkBuilder.link(source: "Word-1!") == "https://enesseval.github.io/kelime/indir.html?k=word&p=ios")
        #expect(ShareLinkBuilder.link(source: "abcdefghijklmnopqrstuvwxyz").contains("k=abcdefghijklmnop&"))
        let offer = ShareMomentOffer(moment: .streak, key: "streak.7", number: 7)
        #expect(offer.title == "7 günlük seri!")
        #expect(ShareLinkBuilder.text(summary: offer.summary, source: "streak")
                == "7 gündür her gün İngilizce çalışıyorum. Kilit Kelime ile kilit ekranında her gün İngilizce: https://enesseval.github.io/kelime/indir.html?k=streak&p=ios")
        #expect(ShareMomentOffer(moment: .listDone, number: 12, name: "Seyahat").title == "Seyahat listesini bitirdin")
        #expect(ShareMomentOffer(moment: .listDone, number: 12, name: "Seyahat").summary == "Seyahat listemdeki 12 kelimenin hepsini öğrendim.")
        #expect(ShareMomentOffer(moment: .exam, number: 100, name: "YDS").title == "YDS listesinden 100 kelime")
        #expect(ShareMomentOffer(moment: .words, number: 250).title == "250 kelimeye ulaştın")
        #expect(ShareMomentOffer(moment: .weekly, number: 14).summary == "Bu hafta 14 yeni İngilizce kelime öğrendim.")
        #expect(ShareMomentOffer(moment: .puzzle, time: "3:12").title == "İpucusuz çözdün · 3:12")
        #expect(ShareMomentOffer(moment: .round, number: 10).title == "10/10, hepsi doğru")
        #expect(ShareMomentOffer(moment: .round, number: 10).summary == "10 kelimelik turu hatasız bitirdim.")
    }

    @Test func stateRoundTrips() throws {
        var state = ShareMomentState()
        _ = ShareMomentPolicy.evaluate(round(), context: ctx(3), state: &state)
        let back = try JSONDecoder().decode(ShareMomentState.self, from: JSONEncoder().encode(state))
        #expect(back == state)
    }
}
