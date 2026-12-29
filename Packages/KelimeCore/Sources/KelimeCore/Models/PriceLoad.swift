import Foundation

/// Why the store prices did not come (the `reason` of `paywall.pricesFailed`).
public enum PriceFailure: String, Sendable, CaseIterable {
    case network, timeout, empty, other

    /// Reads an error and the errors under it, as (domain, code) pairs: a URL error or
    /// RevenueCat's network (10) and offline (35) codes are `network`, anything else `other`.
    public static func classify(_ chain: [(domain: String, code: Int)]) -> PriceFailure {
        let network = chain.contains { error in
            error.domain == NSURLErrorDomain || (error.domain.hasPrefix("RevenueCat.") && (error.code == 10 || error.code == 35))
        }
        return network ? .network : .other
    }
}

/// The loading of the store prices (docs/SYNC.md, 1.5 düzeltmeleri). Every try has a number, so
/// that an earlier try that answers late cannot fail a newer one; prices are taken from any try.
public struct PriceLoad: Equatable, Sendable {
    public enum Phase: Equatable, Sendable {
        case idle, loading, loaded
        case failed(PriceFailure)
    }

    /// A try that has not answered by now counts as failed.
    public static let limit: Duration = .seconds(15)

    public private(set) var phase: Phase = .idle
    public private(set) var attempt = 0
    /// Goes up with every failure, so a screen sees each one, also two alike in a row.
    public private(set) var failures = 0

    public init() {}

    /// The new try's number, or nil while one is running (within its limit) or the prices are here.
    public mutating func start() -> Int? {
        guard phase != .loading, phase != .loaded else { return nil }
        phase = .loading
        attempt += 1
        return attempt
    }

    public mutating func timedOut(_ attempt: Int) { fail(attempt, .timeout) }

    public mutating func failed(_ attempt: Int, _ reason: PriceFailure) { fail(attempt, reason) }

    public mutating func answered(_ attempt: Int, hasPrices: Bool) {
        if hasPrices { phase = .loaded } else { fail(attempt, .empty) }
    }

    private mutating func fail(_ attempt: Int, _ reason: PriceFailure) {
        guard attempt == self.attempt, phase == .loading else { return }
        phase = .failed(reason)
        failures += 1
    }
}

/// What the buy button of the paywall and the trial-ended page shows.
public enum BuyButtonState: Equatable, Sendable {
    /// The chosen plan has its price.
    case ready
    /// No price yet.
    case loading
    /// No price came: the button tries again.
    case failed
    /// Other plans have prices, the chosen one does not.
    case planMissing

    public init(hasSelected: Bool, hasAny: Bool, phase: PriceLoad.Phase) {
        if hasSelected {
            self = .ready
        } else if hasAny {
            self = .planMissing
        } else if case .failed = phase {
            self = .failed
        } else {
            self = .loading
        }
    }

    public static let loadingTitle = "Fiyatlar yükleniyor"
    public static let retryTitle = "Tekrar dene"
    public static let failedLine = "Fiyatlar yüklenemedi. İnternetini kontrol et."
}

/// `paywall.pricesFailed` goes at most once for each opening of a page: the page keeps one of these.
public struct PricesFailedReport: Sendable {
    private var sent = false

    public init() {}

    public mutating func signal(_ load: PriceLoad, source: PaywallTrigger) -> UsageSignal? {
        guard !sent, case .failed(let reason) = load.phase else { return nil }
        sent = true
        return .paywallPricesFailed(source: source, reason: reason)
    }
}
