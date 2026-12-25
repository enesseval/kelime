import Foundation
import Testing
@testable import KelimeCore

/// docs/SYNC.md, 1.4.4 ekleri: the widget reminder, the Kilit çiçeği and the YDS price.
struct WidgetPromptTests {
    func day(_ d: Int) -> LocalDate { LocalDate(year: 2026, month: 12, day: 1).adding(days: d - 1) }

    func visible(_ state: WidgetPrompt.State, _ d: Int, present: Bool? = false, onboardingDone: Bool = true) -> Bool {
        WidgetPrompt.isVisible(widgetPresent: present, onboardingDone: onboardingDone, state: state, today: day(d))
    }

    @Test func showsOnTheFirstDayAndOnceMoreFromTheThird() {
        var state = WidgetPrompt.State()
        #expect(visible(state, 1))
        state = WidgetPrompt.noteShown(state, on: day(1))
        #expect(visible(state, 1))               // the rest of that day
        #expect(!visible(state, 2))
        #expect(visible(state, 3))
        state = WidgetPrompt.noteShown(state, on: day(3))
        #expect(visible(state, 3))
        #expect(!visible(state, 4) && !visible(state, 5) && !visible(state, 30))
        #expect(WidgetPrompt.noteShown(state, on: day(30)) == state)
    }

    @Test func theSecondDayIsTheFirstOpeningAfterTheGap() {
        let state = WidgetPrompt.noteShown(.init(), on: day(1))
        #expect(visible(state, 9))
    }

    @Test func closingHidesItForThatDayOnly() {
        var state = WidgetPrompt.noteShown(.init(), on: day(1))
        state.dismissedOn = day(1)
        #expect(!visible(state, 1))
        #expect(!visible(state, 2))
        #expect(visible(state, 3))
    }

    @Test func addedMeansNeverAgain() {
        let state = WidgetPrompt.State(added: true)
        #expect(!visible(state, 1) && !visible(state, 3))
    }

    @Test func nothingWithAWidgetBeforeTheAnswerOrInOnboarding() {
        #expect(!visible(.init(), 1, present: true))
        #expect(!visible(.init(), 1, present: nil))
        #expect(!visible(.init(), 1, onboardingDone: false))
    }

    @Test func texts() {
        #expect(WidgetPrompt.title == "Kelimeler kilit ekranına gelmiyor")
        #expect(WidgetPrompt.text == "Uygulamadan tam verim almak için widget'ı ekle. 30 saniye sürer, bahçene de özel bir çiçek gelir.")
        #expect(LockFlower.tapLine == "Kilit çiçeği · Widget'ı eklediğin için")
    }

    // MARK: Kilit çiçeği

    @Test func theFlowerIsEarnedOnceAndKept() {
        let start = LockFlower.State()
        #expect(LockFlower.earning(start, widgetPresent: nil) == nil)
        #expect(LockFlower.earning(start, widgetPresent: false) == nil)
        let earned = LockFlower.earning(start, widgetPresent: true)!
        #expect(earned.earned && !earned.celebrated)
        #expect(LockFlower.earning(earned, widgetPresent: true) == nil)
        #expect(LockFlower.earning(earned, widgetPresent: false) == nil)   // removing the widget changes nothing
    }

    @Test func theCelebrationWaitsForAFreeScreenAndComesOnce() {
        var state = LockFlower.State(earned: true)
        #expect(!LockFlower.celebrationDue(state, screenFree: false))
        #expect(LockFlower.celebrationDue(state, screenFree: true))
        state.celebrated = true
        #expect(!LockFlower.celebrationDue(state, screenFree: true))
        #expect(!LockFlower.celebrationDue(.init(), screenFree: true))
    }

    func plants(_ n: Int) -> [Plant] {
        (0..<n).map { Plant(cardID: "c\($0)", word: "w\($0)", stage: .flower, thirsty: $0 < 2, lastAnsweredOn: nil) }
    }

    @Test func theFlowerTakesTheFirstSlotAndStaysOutOfTheCounts() {
        let list = plants(6)
        let spots = Garden.spots(list, lockFlower: true)
        #expect(spots.first == .lockFlower && spots.count == 7)
        #expect(spots[1] == .plant(list[0]))
        #expect(Garden.spots(list, lockFlower: false).count == 6)
        // Counts come from the plants, which the flower is not one of.
        #expect(Garden.summaryLine(plants: list.count, thirsty: list.filter(\.thirsty).count) == "6 bitki · 2 susamış")
        #expect(Garden.stageCounts(list)[.flower] == 6)
        #expect(Garden.thirstyIDs(list) == ["c0", "c1"])
    }

    @Test func anEmptyGardenStillHasTheFlower() {
        #expect(Garden.spots([], lockFlower: true) == [.lockFlower])
        #expect(Garden.spots([], lockFlower: false).isEmpty)
    }

    @Test func theShareImageKeepsItsLimit() {
        let spots = Garden.spots(plants(40), lockFlower: true, limit: Garden.shareMaxPlants)
        #expect(spots.count == 25 && spots.first == .lockFlower)
    }

    // MARK: YDS price

    @Test func ydsPriceFollowsTheCurrency() {
        let price = Decimal(string: "149.99")!
        #expect(YDSPlan.priceText(price, currency: "TRY", storeText: "₺149,99") == "149,99 TL")
        #expect(YDSPlan.priceText(Decimal(string: "4.99")!, currency: "USD", storeText: "$4.99") == "$4.99")
        #expect(YDSPlan.priceText(price, currency: nil, storeText: "x") == "x")
    }
}
