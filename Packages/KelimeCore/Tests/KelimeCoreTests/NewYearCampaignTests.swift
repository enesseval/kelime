import Foundation
import Testing
@testable import KelimeCore

struct NewYearCampaignTests {
    let meta: [String: Any] = ["campaign": "newyear", "ends": "2027-01-07T23:59:00+03:00",
                               "lifetime_was": "599,99 TL", "yearly_after": "249,99 TL"]
    let now = try! Date("2026-12-28T09:00:00Z", strategy: .iso8601)
    func day(_ d: Int, month: Int = 1, year: Int = 2027) -> LocalDate { LocalDate(year: year, month: month, day: d) }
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

    // The Bugün card (1.4.4 ekleri).

    @Test func cardOnTheTwentyFifthOfDecember() {
        let today = day(25, month: 12, year: 2026)
        #expect(campaign.bannerVisible(isLifetime: false, state: .init(), today: today))
        #expect(campaign.daysLeftLabel(today: today) == "Son 14 gün")
        #expect(campaign.untilLine == "7 Ocak'a kadar")
        #expect(campaign.oldPriceText(discounted: true) == "599,99 TL")
    }

    @Test func cardOnTheLastDaysAndAfter() {
        #expect(campaign.daysLeftLabel(today: day(6)) == "Son 2 gün")
        #expect(campaign.daysLeftLabel(today: day(7)) == "Bugün son gün")
        #expect(campaign.bannerVisible(isLifetime: false, state: .init(), today: day(7)))
        #expect(!campaign.bannerVisible(isLifetime: false, state: .init(), today: day(8)))
    }

    @Test func noOldPriceWithoutDiscountOrInAnotherCurrency() {
        #expect(campaign.oldPriceText(discounted: false) == nil)
        #expect(campaign.discountLabel(price: Decimal(string: "399.99")!, currency: "TRY") == "%33 indirim")
        #expect(campaign.discountLabel(price: Decimal(string: "599.99")!, currency: "TRY") == nil)
        #expect(campaign.discountLabel(price: Decimal(string: "9.99")!, currency: "USD") == nil)
        #expect(campaign.discountLabel(price: Decimal(string: "9.99")!, currency: nil) == nil)
    }

    @Test func pricesAreWrittenLikeTheMetadata() {
        #expect(NewYearCampaign.tl(Decimal(string: "399.99")!) == "399,99 TL")
        #expect(NewYearCampaign.tl(Decimal(string: "1299.9")!) == "1.299,90 TL")
        #expect(NewYearCampaign.tl(Decimal(250)) == "250,00 TL")
    }

    @Test func noOldPriceWithoutADiscount() {
        #expect(campaign.startBody(price: "599,99 TL", discounted: false) == "Yılbaşına özel ömür boyu Pro 599,99 TL. Teklif 7 Ocak'ta bitiyor.")
    }

    @Test func discountIsComputedAndRoundedDown() {
        #expect(campaign.discountLabel(price: Decimal(string: "399.99")!) == "%33 indirim")
        #expect(campaign.discountLabel(price: Decimal(string: "599.99")!) == nil)
        #expect(campaign.discountLabel(price: Decimal(string: "700")!) == nil)
        #expect(campaign.discountLabel(price: Decimal(string: "599.00")!) == nil)
        #expect(NewYearCampaign.amount("1.299,99 TL") == Decimal(string: "1299.99"))
    }

    @Test func dismissHidesTheDayAndThreeMoreAndReturnsOnTheFourth() {
        let c = campaign
        var state = NewYearCampaign.BannerState()
        #expect(c.bannerVisible(isLifetime: false, state: state, today: day(1)))
        state.dismissedOn = day(1)
        #expect(!c.bannerVisible(isLifetime: false, state: state, today: day(2)))
        #expect(!c.bannerVisible(isLifetime: false, state: state, today: day(3)))
        #expect(!c.bannerVisible(isLifetime: false, state: state, today: day(4)))
        #expect(c.bannerVisible(isLifetime: false, state: state, today: day(5)))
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

    var cal: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Istanbul")!; return c }
    func at(_ s: String) -> Date { try! Date(s, strategy: .iso8601) }   // UTC

    @Test func startNotificationTimeAndTexts() {
        // 10:00 Istanbul + 3h = 13:00: as is.
        #expect(NewYearCampaign.startDate(launch: at("2026-12-28T07:00:00Z"), calendar: cal) == at("2026-12-28T10:00:00Z"))
        // 19:00 + 3h = 22:00: next day 12:00.
        #expect(NewYearCampaign.startDate(launch: at("2026-12-28T16:00:00Z"), calendar: cal) == at("2026-12-29T09:00:00Z"))
        // 04:00 + 3h = 07:00: that day 12:00.
        #expect(NewYearCampaign.startDate(launch: at("2026-12-28T01:00:00Z"), calendar: cal) == at("2026-12-28T09:00:00Z"))
        let list = campaign.notifications(price: "399,99 TL", isLifetime: false, allowed: true, enabled: true, startAlreadyPlanned: false, now: at("2026-12-28T07:00:00Z"), calendar: cal)
        #expect(list.map(\.kind) == [.start, .lastday])
        #expect(list[0].title == "Yeni yıla İngilizceyle girelim mi?")
        #expect(list[0].body == "Yılbaşına özel ömür boyu Pro 599,99 TL yerine 399,99 TL. Teklif 7 Ocak'ta bitiyor.")
        #expect(list[1].title == "Yarın son gün")
        #expect(list[1].body == "Ömür boyu Pro'da yılbaşı fiyatı yarın bitiyor: 399,99 TL.")
        let parts = cal.dateComponents([.month, .day, .hour], from: list[1].date)
        #expect(parts.month == 1 && parts.day == 6 && parts.hour == 12)
    }

    @Test func notificationRules() {
        let now = at("2026-12-28T07:00:00Z")
        func plan(lifetime: Bool = false, allowed: Bool = true, enabled: Bool = true, started: Bool = false, now: Date = now) -> [NewYearCampaign.NotificationKind] {
            campaign.notifications(price: "x", isLifetime: lifetime, allowed: allowed, enabled: enabled, startAlreadyPlanned: started, now: now, calendar: cal).map(\.kind)
        }
        #expect(plan(lifetime: true).isEmpty)
        #expect(plan(allowed: false).isEmpty)
        #expect(plan(enabled: false).isEmpty)
        #expect(plan(started: true) == [.lastday])           // the start one only once
        // First launch on 6 January: only the last-day one (or none when 12:00 has passed).
        #expect(plan(now: at("2027-01-06T05:00:00Z")) == [.lastday])
        #expect(plan(now: at("2027-01-06T10:00:00Z")).isEmpty)
        // Launch on 5 January evening: start moves to 6 Jan 12:00, same day: only the last-day one.
        #expect(plan(now: at("2027-01-05T17:00:00Z")) == [.lastday])
        // Ended campaign: nothing.
        #expect(plan(now: at("2027-01-08T00:00:00Z")).isEmpty)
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

@Suite struct CampaignAmountTests {
    @Test func readsTheNumberOfAPriceText() {
        #expect(NewYearCampaign.amount("599,99 TL") == Decimal(string: "599.99"))
        #expect(NewYearCampaign.amount("1.299,99 TL") == Decimal(string: "1299.99"))
    }
}
