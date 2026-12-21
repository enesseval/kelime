package com.enesseval.kilitkelime.store

import com.revenuecat.purchases.models.Price
import java.util.Locale

/** The campaign's texts write lira as the metadata does ("399,99 TL"); other currencies as the store does. */
fun campaignPrice(price: Price): String =
    if (price.currencyCode == "TRY") String.format(Locale.forLanguageTag("tr-TR"), "%.2f TL", price.amountMicros / 1_000_000.0)
    else price.formatted

/**
 * The campaign's old price ("699,99 TL") written the way the store writes [price] ("₺399,99"), so the
 * struck-through price and the new one share one money format. Falls back to the metadata text.
 */
fun oldPriceLike(price: Price, was: String): String {
    val number = Regex("""\d[\d.,]*\d""").find(price.formatted) ?: return was
    val digits = was.filter { it.isDigit() || it == ',' }.replace(',', '.').toDoubleOrNull() ?: return was
    val m = number.value
    val decimal = if (m.length > 3 && m[m.length - 3] in ".,") m[m.length - 3].toString() else ","
    val text = String.format(Locale.ROOT, "%.2f", digits).replace(".", decimal)
    return price.formatted.replaceRange(number.range, text)
}
