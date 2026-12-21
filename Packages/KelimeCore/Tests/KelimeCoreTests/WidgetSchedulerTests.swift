import Foundation
import Testing
@testable import KelimeCore

struct WidgetSchedulerTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let istanbul = TimeZone(identifier: "Europe/Istanbul")!

    func calendar(_ tz: TimeZone) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = tz
        return c
    }

    func date(_ s: String) -> Date { try! Date(s, strategy: .iso8601) }

    @Test func neverRepeatsWithinTwentySlots() {
        var rng = SeededGenerator(seed: 1)
        let pool = (0..<25).map { SchedulerCandidate(cardID: "c\($0)", state: $0 < 5 ? .struggling : .new) }
        var history: [String] = []
        for _ in 0..<2000 {
            let id = WidgetScheduler.pick(from: pool, recent: history.reversed(), now: now, using: &rng)!
            #expect(!history.suffix(20).contains(id))
            history.append(id)
        }
    }

    @Test func sevenOfTenSlotsTakeTheLowestScoreAndThreeAHigherOne() {
        var rng = SeededGenerator(seed: 42)
        let pool = (0..<200).map { SchedulerCandidate(cardID: "c\($0)", state: .new, lastShownAt: now - Double($0) * 3600, score: $0 < 100 ? 0 : 8) }
        var low = 0, high = 0
        var history: [String] = []
        for _ in 0..<5000 {
            let id = WidgetScheduler.pick(from: pool, recent: history.reversed(), now: now, using: &rng)!
            if pool.first(where: { $0.cardID == id })!.score >= 4 { high += 1 } else { low += 1 }
            history.append(id)
        }
        let share = Double(high) / Double(low + high)
        #expect((0.27...0.33).contains(share))
    }

    @Test func lowestScoreComesFirstThenLongestUnseen() {
        var rng = SeededGenerator(seed: 7)
        let pool = [
            SchedulerCandidate(cardID: "five", state: .learned, lastShownAt: now - 20 * 24 * 3600, score: 5),
            SchedulerCandidate(cardID: "zeroNew", state: .struggling, lastShownAt: now - 3600, score: 0),
            SchedulerCandidate(cardID: "zeroOld", state: .struggling, lastShownAt: now - 50 * 3600, score: 0),
            SchedulerCandidate(cardID: "one", state: .new, score: 1),
        ]
        var picks: [String] = []
        for _ in 0..<400 { picks.append(WidgetScheduler.pick(from: pool, recent: [], now: now, using: &rng)!) }
        #expect(!picks.contains("zeroNew") && !picks.contains("one"))
        #expect(picks.filter { $0 == "zeroOld" }.count > 240)
        // A higher pick is the longest unseen word with score 4+.
        #expect(Set(picks).isSubset(of: ["zeroOld", "five"]))
    }

    @Test func recentlyShownLearnedWordsRestFourteenDays() {
        var rng = SeededGenerator(seed: 3)
        let pool = [
            SchedulerCandidate(cardID: "fresh", state: .learned, lastShownAt: now - 3600, score: 6),
            SchedulerCandidate(cardID: "old", state: .learned, lastShownAt: now - 30 * 24 * 3600, score: 6),
            SchedulerCandidate(cardID: "due", state: .learned, lastShownAt: now - 3600, due: true, score: 6),
        ]
        for _ in 0..<200 {
            #expect(WidgetScheduler.pick(from: pool, recent: [], now: now, using: &rng) != "fresh")
        }
    }

    @Test func noHigherWordMeansAllSlotsAreLow() {
        var rng = SeededGenerator(seed: 8)
        let pool = (0..<10).map { SchedulerCandidate(cardID: "c\($0)", state: .new, score: $0 % 4) }
        for _ in 0..<200 {
            let id = WidgetScheduler.pick(from: pool, recent: [], now: now, using: &rng)!
            #expect(pool.first { $0.cardID == id }!.score == 0)
        }
    }

    @Test func tinyPoolReusesTheOldestRecentCard() {
        var rng = SeededGenerator(seed: 4)
        let pool = ["a", "b", "c"].map { SchedulerCandidate(cardID: $0, state: .new) }
        // Newest first: "b" was shown longest ago.
        #expect(WidgetScheduler.pick(from: pool, recent: ["a", "c", "b"], now: now, using: &rng) == "b")
    }

    @Test func nothingToPickReturnsNil() {
        var rng = SeededGenerator(seed: 5)
        #expect(WidgetScheduler.pick(from: [], recent: [], now: now, using: &rng) == nil)
    }

    @Test func slotsAlignToLocalDayStart() {
        let cal = calendar(istanbul)
        let at = date("2026-10-13T07:20:00Z") // 10:20 in Istanbul
        #expect(WidgetScheduler.slotStart(containing: at, interval: .threeHours, calendar: cal) == date("2026-10-13T06:00:00Z"))
        #expect(WidgetScheduler.slotStart(containing: at, interval: .thirtyMinutes, calendar: cal) == date("2026-10-13T07:00:00Z"))
        #expect(WidgetScheduler.slotStart(containing: at, interval: .daily, calendar: cal) == date("2026-10-12T21:00:00Z"))
    }

    @Test func slotsCoverTheNext24Hours() {
        let cal = calendar(istanbul)
        let at = date("2026-10-13T07:20:00Z")
        let threeHourly = WidgetScheduler.slots(from: at, interval: .threeHours, calendar: cal)
        #expect(threeHourly.count == 9) // 09:00 … 09:00 next day
        #expect(threeHourly.first == date("2026-10-13T06:00:00Z"))
        #expect(WidgetScheduler.slots(from: at, interval: .thirtyMinutes, calendar: cal).count == 49)
        #expect(WidgetScheduler.slots(from: at, interval: .daily, calendar: cal).count == 2)
        #expect(zip(threeHourly, threeHourly.dropFirst()).allSatisfy { $1.timeIntervalSince($0) == 3 * 3600 })
    }

    @Test func slotsRestartAtMidnightOnDSTDays() {
        // New York's 2026-03-08 is 23 hours long; the next day's slots still start at midnight.
        let cal = calendar(TimeZone(identifier: "America/New_York")!)
        let at = date("2026-03-08T15:00:00Z") // 11:00 EDT
        let slots = WidgetScheduler.slots(from: at, interval: .threeHours, calendar: cal)
        let nextMidnight = cal.startOfDay(for: date("2026-03-09T12:00:00Z"))
        #expect(slots.contains(nextMidnight))
        #expect(slots == slots.sorted())
        #expect(Set(slots).count == slots.count)
        let daily = WidgetScheduler.slots(from: at, interval: .daily, calendar: cal)
        #expect(daily == [cal.startOfDay(for: at), nextMidnight])
    }

    @Test func deckEntitlement() {
        #expect(DeckID.entitled(enabled: [.b1, .yds]) == [.b1, .yds])
        #expect(DeckID.entitled(enabled: []) == [.a2, .b1])
    }
}
