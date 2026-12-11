import Foundation
import GRDB
import Testing
@testable import KelimeCore

/// Geliştirici › Gün atlat (docs/V1_4_PLAN.md §8): every date rule reads one clock, and moving
/// it forward makes the end-of-trial screen and the 3rd / 7th study day ask come up.
struct DayShiftTests {
    let istanbul = TimeZone(identifier: "Europe/Istanbul")!
    let start = try! Date("2026-12-01T09:00:00Z", strategy: .iso8601)

    func clock(days: Int) -> AppClock { .fixed(start.addingTimeInterval(Double(days) * 86_400), timeZone: istanbul) }

    @Test func devClockMovesByCalendarDays() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = istanbul
        #expect(DevClock.now(offset: 0, real: start, calendar: calendar) == start)
        #expect(DevClock.now(offset: 3, real: start, calendar: calendar) == start.addingTimeInterval(3 * 86_400))
        #expect(LocalDate(DevClock.now(offset: 3, real: start, calendar: calendar), calendar: calendar).string == "2026-12-04")
    }

    @Test func trialSummaryComesDueWhenTheDayMovesPastThreeDays() {
        let manager = ReverseTrialManager(store: MemoryTrialStore())
        #expect(manager.refresh(now: start).justStarted)
        #expect(manager.refresh(now: start.addingTimeInterval(2 * 86_400)).isActive)
        #expect(manager.refresh(now: start.addingTimeInterval(2 * 86_400)).summaryDue == false)
        let after = manager.refresh(now: start.addingTimeInterval(3 * 86_400 + 60))
        #expect(after.hasEnded && after.summaryDue && after.justEnded)
        manager.markSummaryShown()
        #expect(manager.refresh(now: start.addingTimeInterval(4 * 86_400)).summaryDue == false)
    }

    @Test func endNowEndsTheTrialAndKeepsTheSummaryRules() {
        let manager = ReverseTrialManager(store: MemoryTrialStore())
        manager.refresh(now: start)
        manager.devEndNow(now: start.addingTimeInterval(3600))
        let snapshot = manager.refresh(now: start.addingTimeInterval(3600))
        #expect(snapshot.hasEnded && snapshot.summaryDue && !snapshot.justEnded)
        manager.markSummaryShown()
        manager.devEndNow(now: start.addingTimeInterval(7200))
        #expect(manager.refresh(now: start.addingTimeInterval(7200)).summaryDue == false)
    }

    @Test func resetBringsARunningTrialBack() {
        let manager = ReverseTrialManager(store: MemoryTrialStore())
        manager.refresh(now: start)
        _ = manager.refresh(now: start.addingTimeInterval(5 * 86_400))
        manager.devRewind(now: start.addingTimeInterval(3600))
        let back = manager.refresh(now: start.addingTimeInterval(3600))
        #expect(back.isActive && !back.summaryDue)
    }

    @Test func reminderAskComesOnStudyDayOneThreeAndSeven() throws {
        let db = try AppDatabase.inMemory()
        var asks = 0
        var lastAsk: Int?
        var askedOnStudyDay: [Int] = []
        // One study day per skipped day, the learner always says "Şimdi değil".
        for day in 0..<9 {
            try db.writer.write { try Streak.record(.quickReview, on: clock(days: day).today, db: $0) }
            let studyDays = try db.reader.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM streak_day") ?? 0 }
            if ReminderAskRule.nextAsk(asks: asks, studyDays: studyDays, lastAskStudyDays: lastAsk, permissionAsked: false) != nil {
                asks += 1
                lastAsk = studyDays
                askedOnStudyDay.append(studyDays)
            }
        }
        #expect(askedOnStudyDay == [1, 3, 7])
    }

    @Test func skippedDaysCountAsDaysOfTheStreak() throws {
        let db = try AppDatabase.inMemory()
        try db.writer.write { db in
            for day in 0..<3 { try Streak.record(.quickReview, on: clock(days: day).today, db: db) }
        }
        let status = try db.reader.read { try Streak.status(db: $0, clock: clock(days: 2)) }
        #expect(status.current == 3 && status.studiedToday)
        let later = try db.reader.read { try Streak.status(db: $0, clock: clock(days: 3)) }
        #expect(later.atRisk && !later.studiedToday)
    }
}
