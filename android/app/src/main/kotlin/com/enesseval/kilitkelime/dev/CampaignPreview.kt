package com.enesseval.kilitkelime.dev

import com.enesseval.kilitkelime.KilitKelimeApp
import com.enesseval.kilitkelime.core.model.Campaign
import com.enesseval.kilitkelime.notifications.CampaignNotifier
import com.revenuecat.purchases.Package
import com.revenuecat.purchases.PackageType
import com.revenuecat.purchases.models.Period
import com.revenuecat.purchases.models.Price
import com.revenuecat.purchases.models.TestStoreProduct
import kotlinx.coroutines.launch

/**
 * The debug package has no Play products, so RevenueCat never returns the offering's metadata there.
 * This puts the campaign up with made-up products at the list prices, until the app is closed. Nothing can be bought.
 */
object CampaignPreview {
    fun show(app: KilitKelimeApp, price: String, micros: Long) {
        val campaign = Campaign.parse(
            mapOf(
                "campaign" to Campaign.NAME, "ends" to "2027-01-07T23:59:00+03:00",
                "lifetime_was" to "599,99 TL", "yearly_after" to "249,99 TL",
            ),
            app.model.clock.now,
        ) ?: return
        val value = Price(price, micros, "TRY")
        fun pack(id: String, type: PackageType, product: String, cost: Price, period: Period?) =
            Package(id, type, TestStoreProduct(product, product, product, "", cost, period), "default")
        app.purchases.preview(
            campaign,
            listOf(
                pack("\$rc_monthly", PackageType.MONTHLY, "pro.monthly", Price("49,99 TL", 49_990_000, "TRY"), Period(1, Period.Unit.MONTH, "P1M")),
                pack("\$rc_annual", PackageType.ANNUAL, "pro.yearly", Price("249,99 TL", 249_990_000, "TRY"), Period(1, Period.Unit.YEAR, "P1Y")),
                pack("\$rc_lifetime", PackageType.LIFETIME, "pro.lifetime", value, null),
            ),
        )
        CampaignNotifier.preview = campaign to value
    }

    fun notify(app: KilitKelimeApp) {
        app.model.scope.launch { CampaignNotifier.tick(app, later = true) }
    }
}
