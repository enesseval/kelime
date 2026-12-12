import Testing
@testable import KelimeCore

/// The daily reminder plan (docs/V1_1_PLAN.md §1): no reminder on a studied day, the streak text
/// when the streak is at risk.
struct ReminderPlanTests {
    let today = LocalDate(year: 2026, month: 11, day: 13)

    func streak(studied offsets: [Int]) -> StreakStatus {
        Streak.compute(days: Set(offsets.map { today.adding(days: -$0) }), today: today, freezesPerWeek: 1)
    }

    @Test func studiedTodaySkipsTodayAndWarnsTomorrow() {
        let items = ReminderPlan.items(streak: streak(studied: [0, 1, 2]), todayStillAhead: true, today: today)
        #expect(items.first?.offset == 1)
        #expect(items.first?.body == "3 günlük serin bu akşam bitiyor. 2 dakikalık bir tur yeter.")
        #expect(items.dropFirst().allSatisfy { $0.title == ReminderPlan.regularTitle })
        #expect(items.count == ReminderPlan.daysAhead - 1)
    }

    @Test func streakAtRiskChangesTodaysText() {
        let items = ReminderPlan.items(streak: streak(studied: [1, 2]), todayStillAhead: true, today: today)
        #expect(items[0].offset == 0)
        #expect(items[0].title == "Serin bu akşam bitiyor")
        #expect(items[0].body == "2 günlük serin bu akşam bitiyor. 2 dakikalık bir tur yeter.")
        #expect(items[1].title == ReminderPlan.regularTitle)
    }

    @Test func noStreakGetsTheRegularText() {
        let items = ReminderPlan.items(streak: streak(studied: []), todayStillAhead: true, today: today)
        #expect(items.allSatisfy { $0.body == ReminderPlan.regularBody })
        #expect(items.map(\.offset) == Array(0..<ReminderPlan.daysAhead))
    }

    @Test func passedTimeSkipsToday() {
        let items = ReminderPlan.items(streak: streak(studied: [1]), todayStillAhead: false, today: today)
        #expect(items.first?.offset == 1)
    }

    @Test func thirstyTextsRotateWithTheDay() {
        #expect(ReminderPlan.thirstyText(count: 3, variant: 0) == ("Bahçen susadı 💧", "3 bitkin boynunu büktü. 2 dakikalık bir tur hepsini canlandırır."))
        #expect(ReminderPlan.thirstyText(count: 1, variant: 0).body == "1 bitkin boynunu büktü. 2 dakikalık bir tur onu canlandırır.")
        #expect(ReminderPlan.thirstyText(count: 2, variant: 1) == ("2 bitki seni bekliyor 🌱", "Kelimelerin solmadan bir uğra, küçük bir tekrar yeter."))
        #expect(ReminderPlan.thirstyText(count: 1, variant: 5).body == "Kelimen solmadan bir uğra, küçük bir tekrar yeter.")
        #expect(ReminderPlan.thirstyText(count: 4, variant: 2) == ("Bugün sulama günü 🪴", "4 kelimen unutulmak üzere. Sula, yeniden yeşersinler."))
        #expect(ReminderPlan.thirstyText(count: 1, variant: 2).body == "1 kelimen unutulmak üzere. Sula, yeniden yeşersin.")
        #expect(ReminderPlan.thirstyText(count: 5, variant: 3) == ("Bahçıvan aranıyor 👀", "5 susamış bitki var ve hepsinin gözü sende."))
        #expect(ReminderPlan.thirstyText(count: 1, variant: 3).body == "1 susamış bitki var ve gözü sende.")
        let streak = StreakStatus(current: 0, longest: 0, atRisk: false, studiedToday: false, frozenDays: [], studiedDays: [])
        let items = ReminderPlan.items(streak: streak, todayStillAhead: true, thirsty: Array(repeating: 3, count: 14), today: today)
        for item in items {
            let expected = ReminderPlan.thirstyText(count: 3, variant: today.adding(days: item.offset).dayIndex)
            #expect(item.title == expected.title && item.body == expected.body)
        }
        #expect(Set(items.prefix(4).map(\.title)).count == 4)
    }

    @Test func atRiskStreakKeepsItsOwnText() {
        let items = ReminderPlan.items(streak: streak(studied: [1, 2]), todayStillAhead: true, thirsty: [3], today: today)
        #expect(items[0].title == "Serin bu akşam bitiyor")
    }
}
