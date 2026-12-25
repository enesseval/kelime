import Foundation
import Testing
@testable import KelimeCore

/// docs/SYNC.md, 1.4.4 ekleri, madde 5 and 6.
struct WinterTests {
    func day(_ year: Int, _ month: Int, _ d: Int) -> LocalDate { LocalDate(year: year, month: month, day: d) }

    @Test func theSeasonIsDecemberToTheTwentyEighthOfFebruary() {
        #expect(!WinterTheme.isSeason(day(2026, 11, 30)))
        #expect(WinterTheme.isSeason(day(2026, 12, 1)))
        #expect(WinterTheme.isSeason(day(2027, 1, 15)))
        #expect(WinterTheme.isSeason(day(2027, 2, 28)))
        #expect(!WinterTheme.isSeason(day(2027, 3, 1)))
        #expect(!WinterTheme.isSeason(day(2028, 2, 29)))   // leap year
    }

    @Test func withoutAChoiceItFollowsThePhone() {
        let today = day(2026, 12, 26)
        #expect(WinterTheme.isOn(today: today, choice: nil, systemDark: true))
        #expect(!WinterTheme.isOn(today: today, choice: nil, systemDark: false))
        for dark in [true, false] {
            #expect(!WinterTheme.forcesDark(today: today, choice: nil))
            #expect(WinterTheme.isOn(today: today, choice: true, systemDark: dark))
            #expect(!WinterTheme.isOn(today: today, choice: false, systemDark: dark))
            #expect(!WinterTheme.isOn(today: today, choice: true, systemDark: dark, storeShots: true))
        }
        #expect(WinterTheme.forcesDark(today: today, choice: true))
        #expect(!WinterTheme.forcesDark(today: today, choice: false))
        #expect(!WinterTheme.forcesDark(today: today, choice: true, storeShots: true))
    }

    @Test func nothingAfterTheSeason() {
        let march = day(2027, 3, 1)
        for choice in [Bool?.none, true, false] {
            for dark in [true, false] {
                #expect(!WinterTheme.isOn(today: march, choice: choice, systemDark: dark))
            }
            #expect(!WinterTheme.forcesDark(today: march, choice: choice))
        }
    }

    @Test func theOfferIsForALightPhoneWithoutAChoiceAndNotOnAReminderDay() {
        let today = day(2026, 12, 26)
        func due(_ choice: Bool? = nil, dark: Bool = false, closed: Bool = false, reminder: Bool = false, on: LocalDate? = nil) -> Bool {
            WinterTheme.offerDue(today: on ?? today, choice: choice, systemDark: dark, closed: closed, widgetReminderToday: reminder)
        }
        #expect(due())
        #expect(!due(dark: true))
        #expect(!due(true) && !due(false))
        #expect(!due(closed: true))
        #expect(!due(reminder: true))
        #expect(!due(on: day(2027, 3, 1)))
        #expect(WinterTheme.offerTitle == "Kış teması geldi")
    }

    @Test func brushingClearsOnlyTheColumnsUnderTheFinger() {
        var strip = SnowStrip(count: 20)
        #expect(strip.brush([3, 4], at: 100) == [3, 4])
        let now = strip.coverage(at: 101)
        #expect(now[3] == 0 && now[4] == 0 && now[5] == 1)
        #expect(strip.brush([3, 4], at: 101).isEmpty)   // already bare
    }

    @Test func sixtyPercentBrushedShedsTheRest() {
        var strip = SnowStrip(count: 10)
        strip.brush([0, 1, 2, 3, 4], at: 0)
        #expect(strip.coverage(at: 1).filter { $0 == 1 }.count == 5)
        let fell = strip.brush([5], at: 1)
        #expect(Set(fell) == [5, 6, 7, 8, 9])
        #expect(strip.coverage(at: 1) == Array(repeating: 0, count: 10))
    }

    @Test func itGrowsBackAfterThreeSecondsInTwentyAndNeverFurther() {
        var strip = SnowStrip(count: 10)
        strip.brush([0], at: 0)
        #expect(strip.coverage(at: 2.9)[0] == 0)
        #expect(abs(strip.coverage(at: 13)[0] - 0.5) < 1e-9)
        #expect(strip.coverage(at: 23)[0] == 1)
        #expect(strip.coverage(at: 500) == Array(repeating: 1, count: 10))
        #expect(strip.fullTime() == 23)
        #expect(!strip.isFull(at: 22) && strip.isFull(at: 23))
    }

    @Test func brushingWhileItRefillsStartsTheWaitAgain() {
        var strip = SnowStrip(count: 10)
        strip.brush([0], at: 0)
        strip.brush([1], at: 13)
        #expect(abs(strip.coverage(at: 15.9)[0] - 0.5) < 1e-9)
        #expect(strip.coverage(at: 15.9)[1] == 0)
        #expect(strip.coverage(at: 36)[1] == 1)
    }

    @Test func withoutAnimationItIsBackAtOnce() {
        var strip = SnowStrip(count: 10)
        strip.brush([0], at: 0, animated: false)
        #expect(strip.coverage(at: 2.9, animated: false)[0] == 0)
        #expect(strip.coverage(at: 3, animated: false)[0] == 1)
        #expect(strip.fullTime(animated: false) == 3)
    }

    @Test func onlySidewaysDragsSweep() {
        #expect(SnowSweep.starts(dx: 12, dy: 3))
        #expect(SnowSweep.starts(dx: -9, dy: -2))
        #expect(!SnowSweep.starts(dx: 3, dy: 12))
        #expect(!SnowSweep.starts(dx: 0, dy: 0))   // a tap
    }

    @Test func theFingerCoversItsRadius() {
        #expect(SnowSweep.columns(x: 30, width: 6, count: 100) == [1, 2, 3, 4, 5, 6, 7, 8])
        #expect(SnowSweep.columns(x: -40, width: 6, count: 100).isEmpty)
    }

    @Test func theShapeStaysTheSameForACardAndStaysInBounds() {
        let a = SnowShape.profile(id: "u1", count: 60)
        #expect(a == SnowShape.profile(id: "u1", count: 60))
        #expect(a != SnowShape.profile(id: "u2", count: 60))
        #expect(a.allSatisfy { $0 >= 0 && $0 <= 1 })
        #expect(a.map { SnowShape.rise($0, from: 4, to: 8) }.allSatisfy { $0 >= 4 && $0 <= 8 })
    }
}
