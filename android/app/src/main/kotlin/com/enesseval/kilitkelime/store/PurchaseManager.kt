package com.enesseval.kilitkelime.store

import com.enesseval.kilitkelime.core.model.YDSPlan
import com.enesseval.kilitkelime.core.model.Campaign
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.notifications.CampaignNotifier
import android.app.Activity
import android.content.Context
import com.enesseval.kilitkelime.BuildConfig
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.model.PaywallSignals
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import com.enesseval.kilitkelime.core.model.PriceLoad
import com.enesseval.kilitkelime.core.model.ProEntitlement
import com.enesseval.kilitkelime.data.AppModel
import com.revenuecat.purchases.CustomerInfo
import com.revenuecat.purchases.LogLevel
import com.revenuecat.purchases.Package
import com.revenuecat.purchases.PeriodType
import com.revenuecat.purchases.PackageType
import com.revenuecat.purchases.PurchaseParams
import com.revenuecat.purchases.Purchases
import com.revenuecat.purchases.PurchasesConfiguration
import com.revenuecat.purchases.PurchasesErrorCode
import com.revenuecat.purchases.PurchasesException
import com.revenuecat.purchases.PurchasesTransactionException
import com.revenuecat.purchases.awaitCustomerInfo
import com.revenuecat.purchases.awaitLogIn
import com.revenuecat.purchases.awaitLogOut
import com.revenuecat.purchases.awaitOfferings
import com.revenuecat.purchases.awaitPurchase
import com.revenuecat.purchases.awaitRestore
import com.revenuecat.purchases.interfaces.UpdatedCustomerInfoListener
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

/**
 * Pro through RevenueCat (port of `PurchaseManager.swift`): entitlement `kelime_widget_pro`, products
 * pro.monthly, pro.yearly (7-day trial) and pro.lifetime. The RevenueCat user id is the Supabase
 * user id when signed in, so a purchase on iOS unlocks Android and the other way round.
 */
class PurchaseManager(private val context: Context, private val model: AppModel) {
    enum class Result { PURCHASED, PENDING, CANCELLED }

    data class State(
        val packages: List<Package> = emptyList(),
        val loading: Boolean = false,
        val error: String? = null,
        /** The offering's new year campaign, while it runs (docs/V1_4_3_PLAN.md §7.1). */
        val campaign: Campaign? = null,
        /** The YDS plan's package; null until the store has the product. */
        val plan: Package? = null,
        /** Why there are no prices ([PriceLoad] reasons); null while loading and once they are here. */
        val failure: String? = null,
    ) {
        val monthly get() = packages.firstOrNull { it.packageType == PackageType.MONTHLY }
        val annual get() = packages.firstOrNull { it.packageType == PackageType.ANNUAL }
        val lifetime get() = packages.firstOrNull { it.packageType == PackageType.LIFETIME }

        /** How much cheaper a year is than twelve months, in percent. */
        val annualSaving: Int?
            get() {
                val m = monthly?.product?.price?.amountMicros ?: return null
                val a = annual?.product?.price?.amountMicros ?: return null
                val twelve = m * 12.0
                if (twelve <= 0) return null
                val saving = ((1 - a / twelve) * 100).toInt()
                return saving.takeIf { it > 0 }
            }
    }

    private var priceLoad = PriceLoad.State()

    private val _state = MutableStateFlow(State())
    val state: StateFlow<State> = _state.asStateFlow()

    val configured: Boolean get() = BuildConfig.REVENUECAT_KEY.isNotEmpty()

    /**
     * Sets RevenueCat up. Called in `Application.onCreate`, and again by every function that uses
     * `Purchases.sharedInstance`, so that no path can reach it before it exists.
     */
    @Synchronized
    fun configure(): Boolean {
        if (!configured) return false
        if (!Purchases.isConfigured) {
            Purchases.logLevel = LogLevel.WARN
            Purchases.configure(PurchasesConfiguration.Builder(context, BuildConfig.REVENUECAT_KEY).build())
        }
        return true
    }

    fun start() {
        if (!configure()) {
            model.scope.launch { refreshEntitlement() }
            return
        }
        Purchases.sharedInstance.updatedCustomerInfoListener = UpdatedCustomerInfoListener { info ->
            model.scope.launch { apply(info) }
        }
        model.scope.launch {
            runCatching { apply(Purchases.sharedInstance.awaitCustomerInfo()) }
            loadProducts()
        }
    }

    /** Debug builds only (dev/CampaignPreview.kt): a campaign and a lifetime plan that cannot be bought. */
    fun preview(campaign: Campaign, packages: List<Package>) {
        if (BuildConfig.DEBUG) _state.value = State(packages, false, null, campaign)
    }

    /**
     * Starts loading unless a load is running. Returns at once: the request runs on the app's scope, so
     * neither leaving the page nor the 15 s limit throws its answer away.
     */
    @Synchronized
    fun loadProducts() {
        if (_state.value.packages.isNotEmpty() || priceLoad.loading) return
        if (!configure()) {
            _state.value = _state.value.copy(failure = PriceLoad.OTHER)
            return
        }
        priceLoad = priceLoad.start()
        val attempt = priceLoad.attempt
        _state.value = _state.value.copy(loading = true, error = null, failure = null)
        model.scope.launch { fetchProducts(attempt) }
        model.scope.launch {
            delay(PriceLoad.TIMEOUT_MS)
            expire(attempt)
        }
    }

    @Synchronized
    private fun expire(attempt: Int) {
        val next = priceLoad.timedOut(attempt)
        if (next == priceLoad) return
        priceLoad = next
        _state.value = _state.value.copy(loading = false, error = "Ürünler yüklenemedi", failure = next.failure)
    }

    @Synchronized
    private fun loaded(state: State) {
        // No packages is a failure of its own request only; prices are good from any request.
        priceLoad = priceLoad.succeeded()
        _state.value = state
    }

    @Synchronized
    private fun failed(attempt: Int, reason: String) {
        if (attempt != priceLoad.attempt || _state.value.packages.isNotEmpty()) return
        priceLoad = priceLoad.failed(attempt, reason)
        _state.value = _state.value.copy(loading = false, error = "Ürünler yüklenemedi", failure = reason)
    }

    private suspend fun fetchProducts(attempt: Int) {
        try {
            val order = listOf(PackageType.MONTHLY, PackageType.ANNUAL, PackageType.LIFETIME)
            val offerings = Purchases.sharedInstance.awaitOfferings()
            val offering = offerings.current
            val planOffering = offerings[YDSPlan.OFFERING]
            val plan = planOffering?.availablePackages?.firstOrNull()
            val planEnds = planOffering?.metadata?.get("ends") as? String
            model.read { db -> Settings.set(db, SettingKey.YDS_PLAN_ENDS, planEnds) }
            val packages = offering?.availablePackages.orEmpty()
                .sortedBy { order.indexOf(it.packageType).let { i -> if (i < 0) 9 else i } }
            val campaign = offering?.let { Campaign.parse(it.metadata, model.clock.now) }
            if (packages.isEmpty()) {
                // The campaign and the plan came all the same.
                synchronized(this) { if (attempt == priceLoad.attempt) _state.value = _state.value.copy(campaign = campaign, plan = plan) }
                failed(attempt, PriceLoad.EMPTY)
            } else {
                loaded(State(packages, false, null, campaign, plan))
            }
        } catch (e: Exception) {
            failed(attempt, PriceLoad.reason((e as? PurchasesException)?.code?.name))
        }
    }

    suspend fun purchase(activity: Activity, pkg: Package, trigger: PaywallTrigger): Result {
        if (!configure()) return Result.CANCELLED
        Analytics.signal(Analytics.Signal.PURCHASE_STARTED, PaywallSignals.attempt(pkg.product.id, trigger))
        return try {
            val result = Purchases.sharedInstance.awaitPurchase(PurchaseParams.Builder(activity, pkg).build())
            apply(result.customerInfo)
            val trial = result.customerInfo.entitlements[ProEntitlement.ENTITLEMENT]?.periodType == PeriodType.TRIAL
            Analytics.send(Analytics.Event.purchase, PaywallSignals.purchase(trial, pkg.product.id, trigger) +
                (if (_state.value.campaign != null) mapOf("campaign" to Campaign.NAME) else emptyMap()))
            Result.PURCHASED
        } catch (e: PurchasesTransactionException) {
            when {
                e.userCancelled -> {
                    Analytics.signal(Analytics.Signal.PURCHASE_CANCELLED, PaywallSignals.attempt(pkg.product.id, trigger))
                    Result.CANCELLED
                }
                e.code == PurchasesErrorCode.PaymentPendingError -> Result.PENDING
                else -> {
                    Analytics.signal(Analytics.Signal.PURCHASE_FAILED, PaywallSignals.attempt(pkg.product.id, trigger, e.code.name))
                    _state.value = _state.value.copy(error = "Satın alma tamamlanamadı")
                    Result.CANCELLED
                }
            }
        }
    }

    /** The one-time YDS plan (§8.3): not Pro, so it has its own signal. */
    suspend fun purchasePlan(activity: Activity, pkg: Package, source: String): Result {
        if (!configure()) return Result.CANCELLED
        val attempt = mapOf("product" to YDSPlan.PRODUCT, "source" to source)
        _state.value = _state.value.copy(error = null)
        Analytics.signal(Analytics.Signal.PURCHASE_STARTED, attempt)
        return try {
            apply(Purchases.sharedInstance.awaitPurchase(PurchaseParams.Builder(activity, pkg).build()).customerInfo)
            Analytics.send(Analytics.Event.purchase, attempt + ("kind" to "ydsplan"))
            Result.PURCHASED
        } catch (e: PurchasesTransactionException) {
            when {
                e.userCancelled -> {
                    Analytics.signal(Analytics.Signal.PURCHASE_CANCELLED, attempt)
                    Result.CANCELLED
                }
                e.code == PurchasesErrorCode.PaymentPendingError -> Result.PENDING
                else -> {
                    Analytics.signal(Analytics.Signal.PURCHASE_FAILED, attempt + ("error" to e.code.name))
                    _state.value = _state.value.copy(error = "Satın alma tamamlanamadı")
                    Result.CANCELLED
                }
            }
        }
    }

    /**
     * "Satın alımları geri yükle". True only when Google Play returned a real Pro: a subscription, the
     * lifetime purchase or an entitlement bought in the store. The app trial, an invite week (promotional
     * entitlement) and the YDS plan alone are not (docs/SYNC.md, 1.4.3 inceleme öncesi).
     */
    suspend fun restore(): Boolean {
        _state.value = _state.value.copy(error = null)
        if (!configure()) return false
        try {
            val info = Purchases.sharedInstance.awaitRestore()
            apply(info)
            val entitlement = info.entitlements[ProEntitlement.ENTITLEMENT]
            return info.activeSubscriptions.isNotEmpty() ||
                info.allPurchasedProductIds.any { it.startsWith(ProEntitlement.LIFETIME_ID) } ||
                (entitlement?.isActive == true && entitlement.store != com.revenuecat.purchases.Store.PROMOTIONAL)
        } catch (e: PurchasesException) {
            _state.value = _state.value.copy(error = "Geri yükleme tamamlanamadı")
            return false
        }
    }

    /** The toast for a finished [restore]. */
    fun restoreMessage(pro: Boolean): String = when {
        pro -> "Pro geri yüklendi"
        model.ydsPlan.value -> "Planın geri yüklendi"
        else -> _state.value.error ?: RESTORE_NONE
    }

    suspend fun logIn(userID: String) {
        if (!configure()) return
        runCatching { apply(Purchases.sharedInstance.awaitLogIn(userID).customerInfo) }
        // The invite code belongs to the RevenueCat user (§3.1).
        (context.applicationContext as com.enesseval.kilitkelime.KilitKelimeApp).invites.sync()
    }

    suspend fun logOut() {
        if (!configure()) return
        runCatching { apply(Purchases.sharedInstance.awaitLogOut()) }
        (context.applicationContext as com.enesseval.kilitkelime.KilitKelimeApp).invites.sync()
    }

    /** A promotional week was granted on the server: ask RevenueCat, not its cache. */
    suspend fun reloadEntitlement() {
        if (!configure()) return
        Purchases.sharedInstance.invalidateCustomerInfoCache()
        refreshEntitlement()
    }

    /** Reads the entitlement again. */
    suspend fun refreshEntitlement() {
        if (!configure()) {
            model.setPurchased(false)
            return
        }
        runCatching { apply(Purchases.sharedInstance.awaitCustomerInfo()) }
    }

    /** The entitlement, or any of our products owned directly. */
    private suspend fun apply(info: CustomerInfo) {
        val products = info.activeSubscriptions + info.allPurchasedProductIds.filter { it.startsWith(ProEntitlement.LIFETIME_ID) }
        val active = info.entitlements[ProEntitlement.ENTITLEMENT]?.isActive == true || ProEntitlement.isPro(products)
        // A lifetime owner sees nothing of the campaign (§7.3).
        val entitlement = info.entitlements[ProEntitlement.ENTITLEMENT]
        val lifetime = info.allPurchasedProductIds.any { it.startsWith(ProEntitlement.LIFETIME_ID) } ||
            (entitlement?.isActive == true && entitlement.expirationDate == null)
        model.read { db -> Settings.setBool(db, SettingKey.LIFETIME_OWNER, lifetime) }
        // The YDS plan stands beside Pro (§8.1).
        // `pro.lifetime` carries `yds_plan` too; a lifetime owner is Pro, not a plan owner.
        model.setYDSPlan(YDSPlan.PRODUCT in info.allPurchasedProductIds || (!lifetime && info.entitlements[YDSPlan.ENTITLEMENT]?.isActive == true))
        model.setPurchased(active)
        if (lifetime) CampaignNotifier.cancel(context)
    }

    companion object {
        const val RESTORE_NONE = "Bu Google hesabıyla alınmış bir Pro bulunamadı."
    }
}
