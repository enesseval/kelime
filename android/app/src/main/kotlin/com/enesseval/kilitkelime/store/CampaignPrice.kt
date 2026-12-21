package com.enesseval.kilitkelime.store

import com.revenuecat.purchases.models.Price
import java.util.Locale

/** The campaign's texts write lira as the metadata does ("399,99 TL"); other currencies as the store does. */
fun campaignPrice(price: Price): String =
    if (price.currencyCode == "TRY") String.format(Locale.forLanguageTag("tr-TR"), "%.2f TL", price.amountMicros / 1_000_000.0)
    else price.formatted
