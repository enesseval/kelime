import Foundation

/// How a purchase started: the free trial of a plan, or a paid purchase.
public enum PurchaseKind: String, Sendable, CaseIterable {
    case trial
    case paid
}

/// A usage signal as it goes to the analytics service: name and parameters. The rules live
/// here so both the values and the names can be tested and match the Android app exactly.
public struct UsageSignal: Equatable, Sendable {
    public var name: String
    public var parameters: [String: String]

    public init(_ name: String, _ parameters: [String: String] = [:]) {
        self.name = name
        self.parameters = parameters
    }

    /// The paywall opened; `source` is the trigger's name (`moment`, `archive`, ...).
    public static func paywallShown(_ trigger: PaywallTrigger) -> UsageSignal {
        UsageSignal("Usage.paywallShown", ["source": trigger.rawValue])
    }

    /// A list was made from pasted text, a file or Keşfet; `source` is paste, file or discover
    /// (the txt and csv file kinds both count as `file`).
    public static func listImported(count: Int? = nil, matched: Int? = nil, custom: Int? = nil, source: String) -> UsageSignal {
        let source = (source == "txt" || source == "csv") ? "file" : source
        var parameters = ["source": source]
        if let count { parameters["count"] = String(count) }
        if let matched { parameters["matched"] = String(matched) }
        if let custom { parameters["custom"] = String(custom) }
        return UsageSignal("Usage.listImported", parameters)
    }

    /// A purchase went through; `product` is the store product id, `source` the paywall's trigger.
    public static func purchase(kind: PurchaseKind, product: String, source: PaywallTrigger) -> UsageSignal {
        UsageSignal("Usage.purchase", ["kind": kind.rawValue, "product": product, "source": source.rawValue])
    }

    /// A Kilit Kelime widget was seen for the first time; `family` is the WidgetKit family name
    /// (`accessoryRectangular`, `systemSmall`, ...).
    public static func widgetInstalled(family: String) -> UsageSignal {
        UsageSignal("Usage.widgetInstalled", ["family": family])
    }

    /// The paywall was shown as an unprompted offer; `moment` names the rule that opened it.
    public static let paywallMoment = UsageSignal("paywall.moment", ["moment": "studyDays"])

    // MARK: - 1.4.0 measurement (docs/V1_4_PLAN.md §1)

    /// An onboarding page appeared for the first time; `step` counts from 1.
    public static func onboardingStep(_ step: Int, name: String) -> UsageSignal {
        UsageSignal("onboarding.step", ["step": String(step), "name": name])
    }
    public static let placementStarted = UsageSignal("placement.started")
    /// The placement test was skipped or abandoned at question `at` (0 = before it started).
    public static func placementSkipped(at: Int) -> UsageSignal { UsageSignal("placement.skipped", ["at": String(at)]) }

    public enum Game: String, Sendable, CaseIterable { case match, gapfill, sentence, wordsearch }
    public static func gameStarted(_ game: Game) -> UsageSignal { UsageSignal("game.\(game.rawValue).started") }

    /// `plan` is monthly, yearly or lifetime.
    public static func paywallPlanSelected(plan: String, source: PaywallTrigger) -> UsageSignal {
        UsageSignal("paywall.planSelected", ["plan": plan, "source": source.rawValue])
    }
    public static func purchaseStarted(product: String, source: PaywallTrigger) -> UsageSignal {
        UsageSignal("paywall.purchaseStarted", ["product": product, "source": source.rawValue])
    }
    public static func purchaseCancelled(product: String, source: PaywallTrigger) -> UsageSignal {
        UsageSignal("paywall.purchaseCancelled", ["product": product, "source": source.rawValue])
    }
    public static func purchaseFailed(product: String, source: PaywallTrigger, reason: String) -> UsageSignal {
        UsageSignal("paywall.purchaseFailed", ["product": product, "source": source.rawValue, "reason": reason])
    }
    /// The store prices did not load while the page was open; `reason` is network, timeout, empty or other.
    public static func paywallPricesFailed(source: PaywallTrigger, reason: PriceFailure) -> UsageSignal {
        UsageSignal("paywall.pricesFailed", ["source": source.rawValue, "reason": reason.rawValue])
    }
    /// The paywall closed without a purchase; `seconds` is the time on screen, a whole number.
    public static func paywallDismissed(source: PaywallTrigger, seconds: Double) -> UsageSignal {
        UsageSignal("paywall.dismissed", ["source": source.rawValue, "seconds": String(max(0, Int(seconds.rounded())))])
    }

    /// `state` is granted, denied or notAsked.
    public static func reminderPermission(_ state: String) -> UsageSignal { UsageSignal("reminder.permission", ["state": state]) }
    /// Our own reminder card was answered; `ask` is 1, 2 or 3, `result` granted, denied or later.
    public static func reminderAsk(ask: Int, result: String) -> UsageSignal {
        UsageSignal("reminder.ask", ["ask": String(ask), "result": result])
    }

    public static func appCrashed(version: String, build: String, exception: String, frame: String, screen: String) -> UsageSignal {
        UsageSignal("app.crashed", ["version": version, "build": build, "exception": exception, "frame": frame, "screen": screen])
    }

    public static let gardenOpened = UsageSignal("garden.opened")
    public static func gardenWatered(count: Int) -> UsageSignal { UsageSignal("garden.watered", ["count": String(count)]) }
    public static let gardenShared = UsageSignal("garden.shared")

    /// The free trial began (first launch).
    public static let trialStarted = UsageSignal("trial.started")
    /// The free trial ran out (sent once).
    public static let trialEnded = UsageSignal("trial.ended")
}
