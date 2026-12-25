package com.enesseval.kilitkelime

import com.enesseval.kilitkelime.store.campaignPrice
import com.revenuecat.purchases.models.Price
import org.junit.Assert.assertEquals
import org.junit.Test

/** The lifetime and YDS price text (docs/SYNC.md, 1.4.4 §4). */
class CampaignPriceTest {
    @Test fun liraAsTheMetadataWritesIt() = assertEquals("149,99 TL", campaignPrice(Price("₺149,99", 149_990_000, "TRY")))

    @Test fun otherCurrenciesAsTheStoreWrites() = assertEquals("$4.99", campaignPrice(Price("$4.99", 4_990_000, "USD")))
}
