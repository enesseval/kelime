package com.enesseval.kilitkelime.core.model

import java.time.LocalDate
import java.time.LocalDateTime
import java.time.OffsetDateTime
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale

/** The new year campaign (docs/V1_4_3_PLAN.md §7), switched on by the RevenueCat offering's metadata. */
data class Campaign(val ends: OffsetDateTime, val lifetimeWas: String?, val yearlyAfter: String?) {
    val endDay: LocalDate get() = ends.atZoneSameInstant(ISTANBUL).toLocalDate()
    /** The day of the last reminder, and from which a closed banner shows once more. */
    private val reminderDay: LocalDate get() = endDay.minusDays(1)

    /** "7 Ocak'a kadar". */
    val until: String
        get() {
            val suffix = listOf("a", "a", "a", "a", "a", "a", "a", "a", "e", "e", "a", "a")[endDay.monthValue - 1]
            return "${endDay.format(DateTimeFormatter.ofPattern("d MMMM", Locale.forLanguageTag("tr-TR")))}'$suffix kadar"
        }

    /** The card's pill (1.4.4): the days left with today counted, then "Bugün son gün". */
    fun daysLeftLine(today: LocalDate): String {
        val left = java.time.temporal.ChronoUnit.DAYS.between(today, endDay) + 1
        return if (left <= 1) "Bugün son gün" else "Son $left gün"
    }

    val paywallStrip: String get() = "$TITLE · $until"

    /**
     * The old price to show next to the store's, only while the store is really cheaper. It is written
     * in lira, so another currency is never compared with it.
     */
    fun was(priceMicros: Long, currency: String = "TRY"): String? {
        val old = oldPrice() ?: return null
        return lifetimeWas.takeIf { currency == "TRY" && priceMicros > 0 && Math.round(old * 100) > priceMicros / 10_000 }
    }

    private fun oldPrice(): Double? = lifetimeWas?.filter { it.isDigit() || it == ',' }?.replace(',', '.')?.toDoubleOrNull()

    /** [was] is what [was] the function gave for this price. */
    fun bannerLine(price: String, was: String?, today: LocalDate): String = when {
        today >= endDay -> "Ömür boyu Pro $price · bugün son gün"
        was != null -> "Ömür boyu Pro $price ($was yerine) · $until"
        else -> "Ömür boyu Pro $price · $until"
    }

    /** After ×: that day and the next three without, back on the fourth; then once more from 6 January even if closed. */
    fun bannerVisible(today: LocalDate, dismissed: LocalDate?, lifetimeOwner: Boolean): Boolean = when {
        lifetimeOwner -> false
        dismissed == null -> true
        today >= reminderDay -> dismissed < reminderDay
        else -> today >= dismissed.plusDays(4)
    }

    /** "%33 indirim": the old price from the metadata against the store's, rounded down. */
    fun discount(priceMicros: Long, currency: String = "TRY"): Int? {
        if (was(priceMicros, currency) == null) return null
        val old = oldPrice() ?: return null
        return ((1 - priceMicros / 1_000_000.0 / old) * 100).toInt().takeIf { it > 0 }
    }

    enum class Kind(val raw: String) { START("start"), LAST_DAY("lastday") }

    /** What to do now: post [send], and look again at [next]. [skipStart] drops the first one for good. */
    data class Plan(val send: Kind? = null, val next: LocalDateTime? = null, val skipStart: Boolean = false)

    /**
     * At most two notifications (§7.5): the start one between 09:00 and 21:00 (else the next 12:00), the
     * last-day one on 6 January at 12:00; when both fall on 6 January only the latter goes.
     */
    fun notifications(now: LocalDateTime, startDone: Boolean, lastDone: Boolean): Plan {
        val today = now.toLocalDate()
        val last = reminderDay.atTime(12, 0)
        if (!lastDone && today == reminderDay && now >= last) return Plan(Kind.LAST_DAY, skipStart = !startDone)
        val upcoming = last.takeIf { !lastDone && it > now }
        if (startDone) return Plan(next = upcoming)
        val at = when {
            now.hour in 9..20 -> now
            now.hour < 9 -> today.atTime(12, 0)
            else -> today.plusDays(1).atTime(12, 0)
        }
        return when {
            at.toLocalDate() == reminderDay && !lastDone -> Plan(next = upcoming, skipStart = true)
            at == now -> Plan(Kind.START, upcoming)
            else -> Plan(next = at)
        }
    }

    fun title(kind: Kind): String = if (kind == Kind.START) "Yeni yıla ${if (com.enesseval.kilitkelime.core.review.ShareTexts.languageName == "Almanca") "Almancayla" else "İngilizceyle"} girelim mi?" else "Yarın son gün"

    fun body(kind: Kind, price: String, was: String?): String = if (kind == Kind.START) {
        "Yılbaşına özel ömür boyu Pro ${was?.let { "$it yerine " } ?: ""}$price. Teklif 7 Ocak'ta bitiyor."
    } else "Ömür boyu Pro'da yılbaşı fiyatı yarın bitiyor: $price."

    companion object {
        const val NAME = "newyear"
        const val TITLE = "Yılbaşına özel"
        private val ISTANBUL: ZoneId = ZoneId.of("Europe/Istanbul")

        /** Null without the metadata or once `ends` has passed. */
        fun parse(metadata: Map<String, Any?>, now: java.time.Instant): Campaign? {
            if (metadata["campaign"] != NAME) return null
            val ends = runCatching { OffsetDateTime.parse(metadata["ends"] as String) }.getOrNull() ?: return null
            if (!now.isBefore(ends.toInstant())) return null
            return Campaign(ends, metadata["lifetime_was"] as? String, metadata["yearly_after"] as? String)
        }
    }
}

/** The yearly plan's words when the store offers a cheaper first year (§7.2). */
object FirstYear {
    const val BUTTON = "Yıllık Pro'yu al"
    fun note(intro: String, normal: String) = "İlk yıl $intro, sonra yılda $normal"
    fun legal(intro: String, normal: String) =
        "İlk yıl $intro tek seferde alınır; sonra her yıl $normal olarak yenilenir. İstediğin zaman iptal edebilirsin."
}
