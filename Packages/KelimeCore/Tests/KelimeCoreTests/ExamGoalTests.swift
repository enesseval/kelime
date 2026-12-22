import Foundation
import Testing
@testable import KelimeCore

@Suite struct YDSInfoLineTests {
    @Test func firstSessionNamesItself() {
        let today = LocalDate(year: 2026, month: 12, day: 21)
        #expect(ExamGoal.ydsInfoLine(date: ExamGoal.ydsDate, today: today) == "YDS 2027/1 · 28 Mart 2027 · 97 gün kaldı")
    }

    @Test func anotherDateKeepsTheShape() {
        let today = LocalDate(year: 2026, month: 12, day: 21)
        #expect(ExamGoal.ydsInfoLine(date: LocalDate(year: 2027, month: 4, day: 12), today: today) == "YDS · 12 Nisan 2027 · 112 gün kaldı")
        #expect(ExamGoal.ydsInfoLine(date: ExamGoal.ydsDate, today: LocalDate(year: 2027, month: 3, day: 30)) == "YDS 2027/1 · 28 Mart 2027 · sınav günü geçti")
        #expect(ExamGoal.ydsInfoLine(date: ExamGoal.ydsDate, today: ExamGoal.ydsDate) == "YDS 2027/1 · 28 Mart 2027 · sınav bugün")
    }

    @Test func planHeadline() {
        #expect(YDSPlan.headline(daysLeft: 97) == "YDS'ye 97 gün")
        #expect(YDSPlan.headline(daysLeft: 0) == "YDS bugün")
        #expect(YDSPlan.bulletSymbols.count == YDSPlan.bullets.count)
    }

    @Test func inviteStatusIsDueEveryTenMinutes() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(InviteRules.statusDue(last: nil, now: now))
        #expect(!InviteRules.statusDue(last: now.addingTimeInterval(-599), now: now))
        #expect(InviteRules.statusDue(last: now.addingTimeInterval(-600), now: now))
        #expect(InviteRules.refetchDelays == [10, 60, 300])
    }
}
