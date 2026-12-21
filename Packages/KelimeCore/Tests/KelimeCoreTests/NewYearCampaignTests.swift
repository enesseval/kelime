import Foundation
import Testing
@testable import KelimeCore

struct NewYearCampaignTests {
    let meta: [String: Any] = ["campaign": "newyear", "ends": "2027-01-07T23:59:00+03:00",
                               "lifetime_was": "599,99 TL", "yearly_after": "249,99 TL"]
    let now = try! Date("2026-12-28T09:00:00Z", strategy: .iso8601)
    func day(_ d: Int, month: Int = 1) -> LocalDate { LocalDate(year: 2027, month: month, day: d) }
    var campaign: NewYearCampaign { NewYearCampaign.parse(meta, now: now)! }

    @Test func noMetadataMeansNothing() {
        #expect(NewYearCampaign.parse(nil, now: now) == nil)
        #expect(NewYearCampaign.parse([:], now: now) == nil)
        #expect(NewYearCampaign.parse(["campaign": "other", "ends": "2027-01-07T23:59:00+03:00", "lifetime_was": "x"], now: now) == nil)
        #expect(NewYearCampaign.parse(["campaign": "newyear", "lifetime_was": "x"], now: now) == nil)
    }

    @Test func endedMeansNothing() {
        let after = try! Date("2027-01-07T21:00:00Z", strategy: .iso8601)   // 00:00 on the 8th in Istanbul
        #expect(NewYearCampaign.parse(meta, now: after) == nil)
        let before = try! Date("2027-01-07T20:58:00Z", strategy: .iso8601)
        #expect(NewYearCampaign.parse(meta, now: before) != nil)
    }

    @Test func parsesTheFields() {
        let c = campaign
        #expect(c.endsDay == day(7))
        #expect(c.lifetimeWas == "599,99 TL" && c.yearlyAfter == "249,99 TL")
        #expect(c.endsText == "7 Ocak")
        #expect(c.paywallStrip == "Yılbaşına özel · 7 Ocak'a kadar")
    }

    @Test func bannerTexts() {
        #expect(campaign.bannerLine(price: "399,99 TL", today: day(2)) == "Ömür boyu Pro 399,99 TL (599,99 TL yerine) · 7 Ocak'a kadar")
        #expect(campaign.bannerLine(price: "399,99 TL", today: day(7)) == "Ömür boyu Pro 399,99 TL · bugün son gün")
        #expect(campaign.reminderText(price: "399,99 TL") == "Yılbaşı fırsatı yarın bitiyor: Ömür boyu Pro 399,99 TL.")
    }

    @Test func discountIsComputedAndRoundedDown() {
        #expect(campaign.discountLabel(price: Decimal(string: "399.99")!) == "%33 indirim")
        #expect(campaign.discountLabel(price: Decimal(string: "599.99")!) == nil)
        #expect(NewYearCampaign.amount("1.299,99 TL") == Decimal(string: "1299.99"))
    }

    @Test func dismissHidesThreeDaysAndReturnsOnTheSixth() {
        let c = campaign
        var state = NewYearCampaign.BannerState()
        #expect(c.bannerVisible(isLifetime: false, state: state, today: day(1)))
        state.dismissedOn = day(1)
        #expect(!c.bannerVisible(isLifetime: false, state: state, today: day(2)))
        #expect(!c.bannerVisible(isLifetime: false, state: state, today: day(3)))
        #expect(c.bannerVisible(isLifetime: false, state: state, today: day(4)))
        // Closed on the 4th: hidden to the 6th, which brings it back once.
        state.dismissedOn = day(4)
        #expect(!c.bannerVisible(isLifetime: false, state: state, today: day(5)))
        #expect(c.bannerVisible(isLifetime: false, state: state, today: day(6)))
        state.dismissedOn = day(6)
        #expect(!c.bannerVisible(isLifetime: false, state: state, today: day(7)))
        #expect(!c.bannerVisible(isLifetime: false, state: state, today: day(8)))
    }

    @Test func lifetimeOwnersDoNotSeeIt() {
        #expect(!campaign.bannerVisible(isLifetime: true, state: .init(), today: day(1)))
        #expect(campaign.bannerVisible(isLifetime: false, state: .init(), today: day(1)))   // monthly or yearly subscribers see it
    }

    @Test func reminderRules() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        let c = campaign
        let when = c.reminderDate(isPro: false, notificationsAllowed: true, now: now, calendar: calendar)
        let parts = calendar.dateComponents([.month, .day, .hour], from: when!)
        #expect(parts.month == 1 && parts.day == 6 && parts.hour == 12)
        #expect(c.reminderDate(isPro: true, notificationsAllowed: true, now: now, calendar: calendar) == nil)
        #expect(c.reminderDate(isPro: false, notificationsAllowed: false, now: now, calendar: calendar) == nil)
        let late = try! Date("2027-01-06T10:00:00Z", strategy: .iso8601)   // after 12:00 Istanbul
        #expect(c.reminderDate(isPro: false, notificationsAllowed: true, now: late, calendar: calendar) == nil)
    }

    @Test func yearlyTextsFollowTheIntroOffer() {
        let first = YearlyIntroKind.paidFirstYear(price: "179,99 TL", normal: "249,99 TL")
        #expect(YearlyPlanTexts.note(first) == "İlk yıl 179,99 TL, sonra yılda 249,99 TL")
        #expect(YearlyPlanTexts.button(first) == "Yıllık Pro'yu al")
        #expect(YearlyPlanTexts.legal(first) == "İlk yıl 179,99 TL tek seferde alınır; sonra her yıl 249,99 TL olarak yenilenir. İstediğin zaman iptal edebilirsin.")
        for kind in [YearlyIntroKind.trial, .none] {
            #expect(YearlyPlanTexts.note(kind) == nil && YearlyPlanTexts.button(kind) == nil && YearlyPlanTexts.legal(kind) == nil)
        }
    }
}
