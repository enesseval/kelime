import Foundation
import KelimeCore
import Observation
import RevenueCat
import StoreKit

/// Pro through RevenueCat: the "kelime_widget_pro" entitlement, bought with one of the packages of the
/// current offering (monthly, annual with a 7-day trial, lifetime). The entitlement is cached
/// in the shared database for the widget and the gates.
@MainActor
@Observable
final class PurchaseManager {
    /// Pro is sold: own lists beyond the first, sharing, the exam plan, faster widget changes and
    /// the personal puzzle with the archive. Off makes nobody Pro and hides the paywall and the
    /// PRO section, with the purchase code kept.
    static let isOnSale = true
    static let apiKey = "appl_JjGFzNpxOuvScWuVgPqyPEzDTeR"
    static let entitlement = "kelime_widget_pro"

    enum PurchaseResult {
        /// `kind` is trial when the purchase started a free trial of the plan, else paid.
        case purchased(kind: PurchaseKind, product: String)
        case pending, cancelled
        /// The store reported an error; `PurchaseManager.lastError` has the text for the learner.
        case failed
    }

    /// The current offering's packages: monthly, annual, lifetime.
    private(set) var packages: [Package] = []
    /// Pro = bought or on the free 3-day trial (or the developer switch). Stored so views update.
    private(set) var isPro = false
    /// Bought: the entitlement or one of our products, without the trial.
    private(set) var isPurchased = false
    /// The free trial as last read; the state itself lives in the Keychain.
    private(set) var trial = TrialSnapshot(trial: nil, now: AppClock.system.now)
    private let trialManager = ReverseTrialManager(store: KeychainTrialStore(), startsTrials: false)
    private var trialExpiry: Task<Void, Never>?
    private(set) var trialEligible = true
    /// The year-end campaign, read from the offering's metadata; nil when off or ended.
    private(set) var campaignMetadata: NewYearCampaign?
    /// The offering was read at least once this launch (so a missing campaign really means "off").
    private var campaignKnown = false
    /// The offering was read and holds no campaign (or it has ended).
    var campaignIsOff: Bool { campaignKnown && campaign == nil && !devCampaignPreview }
    /// The campaign while it runs (the end date is checked on every read).
    var campaign: NewYearCampaign? {
        if devCampaignPreview {
            // Ends in 12 days, so the card reads like the real one.
            let ends = ISO8601DateFormatter().string(from: AppClock.system.now.addingTimeInterval(12 * 86400))
            return NewYearCampaign.parse(["campaign": "newyear", "ends": ends, "lifetime_was": "699,99 TL"], now: AppClock.system.now)
        }
        guard let campaignMetadata, AppClock.system.now < campaignMetadata.ends else { return nil }
        return campaignMetadata
    }
    /// The old price (struck through, "… yerine", "%N indirim") shows only while the store's lifetime
    /// price really is below `lifetime_was`, in Turkish lira.
    var campaignDiscounted: Bool { devCampaignPreview || campaignDiscount != nil }
    /// `-devscreen campaign` (DevTools only): shows the banner with sample metadata and a sample price.
    var devCampaignPreview = false
    /// The YDS Hazırlık Planı: its package (offering `ydsplan`; nil while the product does not exist),
    /// whether the `yds_plan` entitlement is held, and when the plan ends.
    private(set) var ydsPlanPackage: Package?
    private(set) var ydsPlanOwned = false
    private(set) var ydsPlanEnds = YDSPlan.defaultEnds
    /// The plan is on: held and before the exam's end.
    var ydsPlanActive: Bool { YDSPlan.isActive(entitled: ydsPlanOwned, now: AppClock.system.now, ends: ydsPlanEnds) }
    /// The purchase points show only when the product exists in the store.
    var ydsPlanAvailable: Bool { Self.isOnSale && ydsPlanPackage != nil }
    var ydsPlanPrice: String? {
        // `-devscreen shots-*` (DevTools only): the store price planned for release, for screenshots.
        if DevScreen.isShots { return YDSPlan.priceText(Decimal(string: "149.99")!) }
        return ydsPlanPackage.map {
            let product = $0.storeProduct
            return YDSPlan.priceText(product.priceDecimalNumber.decimalValue, currency: product.currencyCode, storeText: product.localizedPriceString)
        }
    }
    /// A lifetime buyer: no banner, no campaign reminder.
    private(set) var isLifetime = CampaignStore.isLifetimeOwner

    /// What the yearly plan's store offer is (§7.2): a free trial, a first year paid up front, or none.
    var yearlyIntro: YearlyIntroKind {
        let intro = annual?.storeProduct.introductoryDiscount
        let upFront = intro?.paymentMode == .payUpFront ? intro.map {
            (price: $0.localizedPriceString, normal: campaign?.yearlyAfter ?? annual?.storeProduct.localizedPriceString ?? "")
        } : nil
        return .from(eligible: trialEligible, freeTrial: intro?.paymentMode == .freeTrial, paidUpFront: upFront)
    }
    /// The lifetime price as campaign texts write it ("399,99 TL"); the store's text outside Turkey.
    var lifetimeCampaignPrice: String? {
        if devCampaignPreview { return "499,99 TL" }
        guard let product = lifetime?.storeProduct else { return nil }
        return product.currencyCode == "TRY" ? NewYearCampaign.tl(product.priceDecimalNumber.decimalValue) : product.localizedPriceString
    }
    /// The campaign's old price in the store's own money format ("₺699,99", next to "₺399,99").
    var lifetimeWasStoreText: String? {
        guard let campaign, let product = lifetime?.storeProduct, let was = NewYearCampaign.amount(campaign.lifetimeWas),
              let text = product.priceFormatter?.string(from: NSDecimalNumber(decimal: was)) else { return campaign?.lifetimeWas }
        return text
    }
    /// The free-trial texts apply ("7 gün deneme").
    var offersTrial: Bool { yearlyIntro == .trial }
    /// The loading of the prices; the buy buttons read it.
    private(set) var priceLoad = PriceLoad()
    var loadingProducts: Bool { priceLoad.phase == .loading }
    private(set) var lastError: String?
    /// What RevenueCat last reported, for Geliştirici: active entitlements and products.
    private(set) var diagnostics = "Henüz okunmadı"

    private var updatesTask: Task<Void, Never>?
    private weak var app: AppModel?

    /// "Deneme: N gün kaldı" while the free trial runs and nothing is bought.
    var trialDaysLeft: Int? { !isPurchased && trial.isActive ? trial.daysLeft : nil }

    /// The third day's page is due: the first 72 hours are over, not shown yet, nothing bought.
    var trialSummaryDue: Bool { !isPurchased && trial.summaryDue }

    func markTrialSummaryShown() {
        trialManager.markSummaryShown()
        trial = trialManager.refresh(now: AppClock.system.now)
    }

    /// Geliştirici: restarts or ends the trial, then applies the Pro state as at launch.
    func devSetTrial(expired: Bool) async {
        if expired { trialManager.devExpire(now: AppClock.system.now) } else { trialManager.devRestart(now: AppClock.system.now) }
        await refreshEntitlement()
    }

    /// Geliştirici: the trial ends now, then the Pro state is applied as at launch.
    func devEndTrialNow() async {
        trialManager.devEndNow(now: AppClock.system.now)
        await refreshEntitlement()
    }

    /// Geliştirici: after "Sıfırla" the trial is measured against the real day again.
    func devRewindTrial() async {
        trialManager.devRewind(now: AppClock.system.now)
        await refreshEntitlement()
    }

    /// Counts a use of a Pro feature for the third day's page (only while the trial runs).
    func noteTrialUse(_ feature: TrialFeature, key: String? = nil) {
        guard !isPurchased else { return }
        trialManager.note(feature, key: key, now: AppClock.system.now)
    }

    /// Reads the trial, starts it on the first launch ever, sends its signals once and plans a
    /// re-check for the moment it ends.
    private func updateTrial() {
        guard Self.isOnSale else { return }
        // A new install is one that has not finished onboarding yet: only it gets the third day.
        let onboarded = (try? app?.database?.reader.read { db in try Settings.bool(.onboardingDone, in: db) }) ?? nil
        guard let onboarded else { return }
        // An earlier version's user keeps unlimited games, after a reinstall too.
        let unlimited = (try? app?.database?.reader.read { db in try Settings.string(.gameLimit, in: db) == "0" }) ?? false
        let snapshot = trialManager.refresh(now: AppClock.system.now, newInstall: !onboarded, gamesUnlimited: unlimited)
        // A skipped day (Geliştirici) must not report an end that did not happen.
        if snapshot.justEnded, DevClock.dayOffset == 0 { Analytics.send(.trialEnded) }
        trial = snapshot
        trialExpiry?.cancel()
        if snapshot.isActive, let trial = snapshot.trial {
            let wait = trial.remaining(now: snapshot.now) + 0.5
            trialExpiry = Task { [weak self] in
                try? await Task.sleep(for: .seconds(wait))
                guard !Task.isCancelled else { return }
                await self?.refreshEntitlement()
                await self?.app?.presentTrialSummaryIfDue()
            }
        }
    }

    var monthly: Package? { packages.first { $0.packageType == .monthly } }
    var annual: Package? { packages.first { $0.packageType == .annual } }
    var lifetime: Package? { packages.first { $0.packageType == .lifetime } }

    /// How much cheaper a year is than twelve months, in percent, when both exist.
    var annualSaving: Int? {
        guard let monthly, let annual else { return nil }
        let twelve = monthly.storeProduct.priceDecimalNumber.doubleValue * 12
        guard twelve > 0 else { return nil }
        let saving = Int(((1 - annual.storeProduct.priceDecimalNumber.doubleValue / twelve) * 100).rounded(.down))
        return saving > 0 ? saving : nil
    }

    /// Sets RevenueCat up; `Purchases.shared` traps before this. Safe to call again.
    static func configure() {
        guard isOnSale, !Purchases.isConfigured else { return }
        Purchases.logLevel = .warn
        Purchases.configure(withAPIKey: apiKey)
    }

    /// Configures RevenueCat and listens for entitlement changes. Call once at launch.
    func start(app: AppModel) {
        self.app = app
        // The last known purchase, so an offline first launch does not turn a buyer into a free
        // learner (or show them the third day's page).
        if let database = app.database, (try? database.reader.read { db in try ProEntitlement.isPurchasedCached(db: db) }) == true {
            isPurchased = Self.isOnSale
            isPro = Self.isOnSale
        }
        if let database = app.database, (try? database.reader.read { db in try Settings.bool(.ydsPlan, in: db) }) == true {
            ydsPlanOwned = Self.isOnSale
        }
        guard Self.isOnSale else {
            Task { await apply(nil) }
            return
        }
        guard updatesTask == nil else { return }
        Self.configure()
        updatesTask = Task { [weak self] in
            for await info in Purchases.shared.customerInfoStream {
                await self?.apply(info)
            }
        }
        Task { await loadProducts(); await loadYDSPlan() }
    }

    /// Reads the `ydsplan` offering; a missing offering leaves the plan hidden.
    func loadYDSPlan() async {
        guard Self.isOnSale else { return }
        let offering = try? await Purchases.shared.offerings().offering(identifier: YDSPlan.offeringID)
        ydsPlanPackage = offering?.availablePackages.first
        if let ends = YDSPlan.ends(fromMetadata: offering?.metadata) { ydsPlanEnds = ends }
    }

    /// Buys the YDS plan. `source` is today / mistakes / countdown / paywall.
    func purchaseYDSPlan(source: String) async -> PurchaseResult {
        guard let package = ydsPlanPackage else { return .failed }
        lastError = nil
        do {
            let result = try await Purchases.shared.purchase(package: package)
            if result.userCancelled { return .cancelled }
            await apply(result.customerInfo)
            let product = package.storeProduct.productIdentifier
            UsageCounter.count(.purchase, signal: UsageSignal("Usage.purchase", ["kind": "ydsplan", "product": product, "source": source]))
            return .purchased(kind: .paid, product: product)
        } catch {
            let code = (error as NSError).code
            if code == ErrorCode.paymentPendingError.rawValue { return .pending }
            if code == ErrorCode.purchaseCancelledError.rawValue { return .cancelled }
            lastError = "Satın alma tamamlanamadı"
            return .failed
        }
    }

    /// Re-reads the offering's metadata (the campaign switch) and plans or removes the reminder.
    func refreshCampaign() async {
        if let offering = try? await Purchases.shared.offerings().current {
            campaignMetadata = NewYearCampaign.parse(offering.metadata, now: AppClock.system.now)
            campaignKnown = true
        }
        if ydsPlanPackage == nil { await loadYDSPlan() }
        // Offline or before the offering was read: "no campaign" is not known yet, so pending reminders stay.
        guard campaignKnown else { return }
        await CampaignStore.syncNotifications(campaign: campaign, lifetimePrice: lifetimeCampaignPrice, discounted: campaignDiscounted, isLifetime: isLifetime)
    }

    /// Loads the prices. After 15 s without an answer the pages say so and a new try can start;
    /// an answer that still comes later is used.
    func loadProducts() async {
        guard Self.isOnSale, packages.isEmpty, let attempt = priceLoad.start() else { return }
        Task { [weak self] in
            try? await Task.sleep(for: PriceLoad.limit)
            self?.priceLoad.timedOut(attempt)
        }
        do {
            let order: [PackageType] = [.monthly, .annual, .lifetime]
            #if DEBUG
            try await DevPrices.hold(attempt)
            #endif
            let offering = try await Purchases.shared.offerings().current
            campaignMetadata = NewYearCampaign.parse(offering?.metadata, now: AppClock.system.now)
            campaignKnown = true
            let available = offering?.availablePackages ?? []
            if !available.isEmpty {
                packages = available.sorted { (order.firstIndex(of: $0.packageType) ?? 9) < (order.firstIndex(of: $1.packageType) ?? 9) }
                #if DEBUG
                packages = DevPrices.filter(packages)
                #endif
            }
            priceLoad.answered(attempt, hasPrices: !packages.isEmpty)
            if packages.isEmpty { lastError = "Ürünler yüklenemedi" }
            if let annual {
                let status = await Purchases.shared.checkTrialOrIntroDiscountEligibility(product: annual.storeProduct)
                trialEligible = status != .ineligible
            }
        } catch {
            priceLoad.failed(attempt, PriceFailure.classify(Self.errorChain(error)))
            lastError = "Ürünler yüklenemedi"
        }
    }

    private static func errorChain(_ error: any Error) -> [(domain: String, code: Int)] {
        var chain: [(domain: String, code: Int)] = []
        var next: NSError? = error as NSError
        while let current = next, chain.count < 5 {
            chain.append((current.domain, current.code))
            next = current.userInfo[NSUnderlyingErrorKey] as? NSError
        }
        return chain
    }

    /// Buys `package` and sends the paywall's purchase signals (`paywall.purchaseStarted`,
    /// `purchaseCancelled`, `purchaseFailed`, and `Usage.purchase` when it went through), all
    /// with the paywall's `source`.
    func purchase(_ package: Package, source: PaywallTrigger) async -> PurchaseResult {
        let product = package.storeProduct.productIdentifier
        Analytics.send(.purchaseStarted(product: product, source: source))
        let (result, reason) = await buy(package)
        switch result {
        case .purchased(let kind, let product):
            var signal = UsageSignal.purchase(kind: kind, product: product, source: source)
            if campaign != nil { signal.parameters["campaign"] = NewYearCampaign.paywallSource }
            UsageCounter.count(.purchase, signal: signal)
        case .cancelled:
            Analytics.send(.purchaseCancelled(product: product, source: source))
        case .failed:
            Analytics.send(.purchaseFailed(product: product, source: source, reason: reason ?? "unknown"))
        case .pending:
            break
        }
        return result
    }

    private func buy(_ package: Package) async -> (PurchaseResult, reason: String?) {
        lastError = nil
        let eligibleBefore = trialEligible
        do {
            let result = try await Purchases.shared.purchase(package: package)
            if result.userCancelled { return (.cancelled, nil) }
            await apply(result.customerInfo)
            let product = package.storeProduct.productIdentifier
            let onTrial = startedTrial(package: package, info: result.customerInfo, eligibleBefore: eligibleBefore)
            return (.purchased(kind: onTrial ? .trial : .paid, product: product), nil)
        } catch {
            let code = (error as NSError).code
            if code == ErrorCode.paymentPendingError.rawValue { return (.pending, nil) }
            if code == ErrorCode.purchaseCancelledError.rawValue { return (.cancelled, nil) }
            lastError = "Satın alma tamamlanamadı"
            return (.failed, ErrorCode(rawValue: code).map { String(describing: $0) } ?? "code\(code)")
        }
    }

    /// Whether the purchase began a free trial of the plan. The entitlement's period type answers
    /// it; a product not attached to the entitlement falls back to the subscription's own period
    /// type, then to the product's free-trial introductory offer the learner was eligible for.
    private func startedTrial(package: Package, info: CustomerInfo, eligibleBefore: Bool) -> Bool {
        let product = package.storeProduct.productIdentifier
        if let entitlement = info.entitlements.all.values.first(where: { $0.productIdentifier == product }) {
            return entitlement.periodType == .trial
        }
        if let subscription = info.subscriptionsByProductIdentifier[product] { return subscription.periodType == .trial }
        return eligibleBefore && package.storeProduct.introductoryDiscount?.paymentMode == .freeTrial
    }

    /// "Satın alımları geri yükle". Reports only what the App Store gave back, not the free
    /// trial or other grants that may have Pro open already.
    func restore() async -> RestoreOutcome {
        lastError = nil
        let info: CustomerInfo
        do {
            info = try await Purchases.shared.restorePurchases()
        } catch {
            lastError = "Geri yükleme tamamlanamadı"
            return .none
        }
        await apply(info)
        let products = info.activeSubscriptions
            .filter { Self.isAppStore(info.subscriptionsByProductIdentifier[$0]?.store) }
            .union(info.nonSubscriptions.filter { Self.isAppStore($0.store) }.map(\.productIdentifier))
        let entitlement = info.entitlements[Self.entitlement].flatMap { $0.isActive && Self.isAppStore($0.store) ? $0.productIdentifier : nil }
        return .resolve(storeProducts: products, entitlementProduct: entitlement,
                        offerCodeProducts: await Self.offerCodeProducts(), planActive: ydsPlanActive)
    }

    private static func isAppStore(_ store: Store?) -> Bool { store == .appStore || store == .macAppStore }

    /// Products whose current StoreKit transaction was redeemed with an offer code.
    private static func offerCodeProducts() async -> Set<String> {
        var products: Set<String> = []
        for await entitlement in StoreKit.Transaction.currentEntitlements {
            guard case .verified(let transaction) = entitlement else { continue }
            let byCode: Bool
            if #available(iOS 17.2, *) {
                byCode = transaction.offer?.type == .code
            } else {
                byCode = transaction.offerType == .code
            }
            if byCode { products.insert(transaction.productID) }
        }
        return products
    }

    /// The toast after a restore: Pro, the YDS plan, or nothing found.
    func restoreMessage(_ outcome: RestoreOutcome) -> String { outcome.message(error: lastError) }

    /// Reads the entitlement again (e.g. after the developer Pro switch).
    func refreshEntitlement() async {
        guard Self.isOnSale else { return await apply(nil) }
        // No answer (offline) keeps what was known: a buyer is not turned into a free user.
        if let info = try? await Purchases.shared.customerInfo() { await apply(info) } else { await apply(nil, keepPurchase: true) }
    }

    /// Caches the entitlement and rebuilds the widgets when what they see changes. The cache holds
    /// the grant (`is_pro`: bought, or the developer switch), the last known purchase and the
    /// trial's end date; widgets and gates work out "bought or before the end" themselves.
    private func apply(_ info: CustomerInfo?, keepPurchase: Bool = false) async {
        // The entitlement, or any of our products owned directly: a product not attached to the
        // entitlement in RevenueCat must not leave a paying learner on the free plan.
        let entitled = info?.entitlements[Self.entitlement]?.isActive ?? false
        let products = (info?.activeSubscriptions ?? []).union(info?.nonSubscriptions.map(\.productIdentifier) ?? [])
        // No answer keeps what was last known (kept across launches in the database).
        let active = keepPurchase ? isPurchased : (entitled || ProEntitlement.isPro(activeProductIDs: products))
        if let info {
            let entitlements = info.entitlements.active.keys.sorted().joined(separator: ", ")
            diagnostics = "Yetki: \(entitlements.isEmpty ? "yok" : entitlements) · Ürünler: \(products.isEmpty ? "yok" : products.sorted().joined(separator: ", "))"
        }
        if let info {
            let lifetimeBought = info.entitlements[Self.entitlement].map { $0.isActive && $0.expirationDate == nil } ?? false
            // The YDS plan is a non-consumable too, but it is not a lifetime Pro.
            isLifetime = lifetimeBought || info.nonSubscriptions.contains { $0.productIdentifier != YDSPlan.productID }
            ydsPlanOwned = (info.entitlements[YDSPlan.entitlementID]?.isActive ?? false)
                || info.nonSubscriptions.contains { $0.productIdentifier == YDSPlan.productID }
            CampaignStore.isLifetimeOwner = isLifetime
            // A lifetime buyer must not get the campaign reminders later the same day.
            if isLifetime { CampaignStore.cancelAll() }
        }
        updateTrial()
        isPurchased = Self.isOnSale && active
        // A buyer never sees the third day's page.
        if isPurchased, trial.summaryDue { trialManager.markSummaryShown() }
        let grant = Self.isOnSale && (active || DevTools.forcePro)
        isPro = grant || (Self.isOnSale && trial.isActive)
        guard let app, let database = app.database else { return }
        let onSale = Self.isOnSale
        let purchased = isPurchased, trialEnd = onSale ? trial.trial?.proUntil : nil
        let planOwned = ydsPlanOwned, planEnds = Int(ydsPlanEnds.timeIntervalSince1970), hasInfo = info != nil
        let canWriteTrial = trial.trial != nil || !onSale
        // Compared with the state last acted on (kept in the database), not with the state the
        // database implies: a trial that ran out while the app was closed changed nothing there.
        let changed = (try? await database.writer.write { db -> Bool in
            try ProEntitlement.cache(grant, db: db)
            if info != nil || !onSale { try ProEntitlement.cachePurchased(purchased, db: db) }
            if canWriteTrial { try ProEntitlement.cacheTrialEnd(trialEnd, db: db) }
            if hasInfo { try Settings.set(.ydsPlan, planOwned, in: db) }
            try Settings.set(.ydsPlanEnds, planEnds == Int(YDSPlan.defaultEnds.timeIntervalSince1970) ? nil : planEnds, in: db)
            return try ProEntitlement.noteEffective(try ProEntitlement.isPro(db: db), db: db)
        }) ?? false
        if changed {
            await app.write(rebuildQueue: true) { _ in }
        }
    }

    /// Current plan label for Ayarlar.
    var planLabel: String {
        if let days = trialDaysLeft { return "Deneme: \(days) gün kaldı" }
        guard isPro else { return "Ücretsiz" }
        return DevTools.forcePro ? "Pro (geliştirici)" : "Pro"
    }
}
