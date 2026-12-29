import Foundation
import Testing
@testable import KelimeCore

struct PriceLoadTests {
    @Test func buttonStates() {
        #expect(BuyButtonState(hasSelected: true, hasAny: true, phase: .loaded) == .ready)
        #expect(BuyButtonState(hasSelected: false, hasAny: false, phase: .idle) == .loading)
        #expect(BuyButtonState(hasSelected: false, hasAny: false, phase: .loading) == .loading)
        #expect(BuyButtonState(hasSelected: false, hasAny: false, phase: .failed(.network)) == .failed)
        #expect(BuyButtonState(hasSelected: false, hasAny: true, phase: .loaded) == .planMissing)
        #expect(BuyButtonState.loadingTitle == "Fiyatlar yükleniyor")
        #expect(BuyButtonState.retryTitle == "Tekrar dene")
        #expect(BuyButtonState.failedLine == "Fiyatlar yüklenemedi. İnternetini kontrol et.")
    }

    @Test func fifteenSecondsThenRetryAndLateAnswers() throws {
        #expect(PriceLoad.limit == .seconds(15))
        var load = PriceLoad()
        let firstStarted = load.start()
        let first = try #require(firstStarted)
        #expect(load.start() == nil)
        load.timedOut(first)
        #expect(load.phase == .failed(.timeout))
        // Its error coming later changes nothing.
        load.failed(first, .network)
        #expect(load.phase == .failed(.timeout) && load.failures == 1)
        // A retry works while the first call still hangs, and the old one cannot fail it.
        let secondStarted = load.start()
        let second = try #require(secondStarted)
        load.timedOut(first)
        load.failed(first, .other)
        load.answered(first, hasPrices: false)
        #expect(load.phase == .loading)
        // Prices are taken from any try, also a late one.
        load.answered(first, hasPrices: true)
        #expect(load.phase == .loaded)
        load.timedOut(second)
        load.failed(second, .network)
        #expect(load.phase == .loaded && load.start() == nil)
    }

    @Test func latePricesAfterTheLimit() throws {
        var load = PriceLoad()
        let firstStarted = load.start()
        let first = try #require(firstStarted)
        load.timedOut(first)
        load.answered(first, hasPrices: true)
        #expect(load.phase == .loaded)
    }

    @Test func emptyAnswerFails() throws {
        var load = PriceLoad()
        let firstStarted = load.start()
        let first = try #require(firstStarted)
        load.answered(first, hasPrices: false)
        #expect(load.phase == .failed(.empty))
    }

    @Test func reasons() {
        #expect(PriceFailure.classify([(NSURLErrorDomain, -1009)]) == .network)
        #expect(PriceFailure.classify([("RevenueCat.ErrorCode", 10)]) == .network)
        #expect(PriceFailure.classify([("RevenueCat.ErrorCode", 35)]) == .network)
        #expect(PriceFailure.classify([("RevenueCat.ErrorCode", 23), (NSURLErrorDomain, -1001)]) == .network)
        #expect(PriceFailure.classify([("RevenueCat.ErrorCode", 23)]) == .other)
        #expect(PriceFailure.classify([("SKErrorDomain", 10)]) == .other)
    }

    @Test func signalOncePerOpening() throws {
        var load = PriceLoad()
        var page = PricesFailedReport()
        #expect(page.signal(load, source: .lists) == nil)
        let firstStarted = load.start()
        let first = try #require(firstStarted)
        load.failed(first, .network)
        #expect(page.signal(load, source: .lists) == UsageSignal("paywall.pricesFailed", ["source": "lists", "reason": "network"]))
        let secondStarted = load.start()
        let second = try #require(secondStarted)
        load.timedOut(second)
        #expect(page.signal(load, source: .lists) == nil)
        var next = PricesFailedReport()
        #expect(next.signal(load, source: .trialEnded)?.parameters == ["source": "trialEnded", "reason": "timeout"])
    }
}
