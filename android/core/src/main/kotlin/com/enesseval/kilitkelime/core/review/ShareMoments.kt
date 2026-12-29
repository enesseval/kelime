package com.enesseval.kilitkelime.core.review

import com.enesseval.kilitkelime.core.dates.LocalDates
import java.time.LocalDate
import kotlinx.serialization.Serializable

/** A moment worth sharing (docs/V1_4_3_PLAN.md §2.1). The order here is the priority. */
enum class ShareMoment(val raw: String) {
    STREAK("streak"), LIST_DONE("listDone"), EXAM("exam"), WORDS("words"), WEEKLY("weekly"), PUZZLE("puzzle"), ROUND("round");

    /** Asked once for life per threshold (per list for [LIST_DONE]). */
    val once: Boolean get() = this <= WORDS
}

/**
 * One moment that just happened. [value] is the number on the card; [name] the list or exam name, or
 * the puzzle's duration; [id] tells list moments apart.
 */
data class ShareCandidate(val moment: ShareMoment, val value: Int = 0, val name: String = "", val id: String = "") {
    /** The once-for-life key. */
    val key: String
        get() = when (moment) {
            ShareMoment.LIST_DONE -> "list:$id"
            ShareMoment.EXAM -> "exam:$name:$value"
            else -> "${moment.raw}:$value"
        }
}

/** What the rules remember between days; dates as `YYYY-MM-DD`. */
@Serializable
data class ShareState(
    /** Days a card was shown, newest last; only the last week is kept. */
    val asked: List<String> = emptyList(),
    /** Once-for-life moments already reached, asked or not. */
    val used: Set<String> = emptySet(),
    /** Moment raw → the day it was last asked (the 7-day cooldown of weekly, puzzle and round). */
    val last: Map<String, String> = emptyMap(),
    /** "Şimdi değil" (or a cancelled share sheet) in a row. */
    val declines: Int = 0,
    /** The last day of the quiet fortnight. */
    val quietThrough: String? = null,
) {
    fun askedOn(day: LocalDate): Boolean = day.toString() in asked
}

/** Whether to ask, and which moment. Pure: days, counters and the switch in, a moment out. */
object ShareMomentPolicy {
    const val PER_WEEK = 3
    const val TYPE_COOLDOWN_DAYS = 7L
    const val DECLINES_BEFORE_QUIET = 3
    const val QUIET_DAYS = 14L

    val STREAKS = listOf(3, 7, 14, 30, 50, 100, 200, 365)
    val EXAM_WORDS = listOf(50, 100, 250, 500, 750, 1000)
    val WORDS = listOf(50, 100, 250, 500, 1000, 1500, 2000)
    const val MIN_LIST = 10
    const val MIN_ROUND = 10
    const val MIN_WEEK_DAYS = 3
    const val MIN_WEEK_WORDS = 10

    data class Context(
        val today: LocalDate,
        val installDay: LocalDate,
        /** The "Paylaşım önerileri" switch. */
        val enabled: Boolean = true,
        val paywallShownToday: Boolean = false,
        val ratingAskedToday: Boolean = false,
    )

    data class Decision(val ask: ShareCandidate?, val state: ShareState)

    /**
     * Picks the highest moment that may be asked and records it. Every once-for-life moment among the
     * candidates is used up, asked or not: a threshold passed without being asked is never asked later.
     */
    fun decide(candidates: List<ShareCandidate>, state: ShareState, context: Context): Decision {
        val ask = if (blocked(state, context)) null else candidates.sortedBy { it.moment }.firstOrNull { eligible(it, state, context.today) }
        val used = state.used + candidates.filter { it.moment.once }.map { it.key }
        if (ask == null) return Decision(null, state.copy(used = used))
        val today = context.today.toString()
        return Decision(
            ask,
            state.copy(
                asked = (state.asked.filter { recent(it, context.today) } + today),
                used = used,
                last = state.last + (ask.moment.raw to today),
            ),
        )
    }

    /** "Şimdi değil" or a cancelled share sheet. */
    fun declined(state: ShareState, today: LocalDate): ShareState {
        val declines = state.declines + 1
        return if (declines < DECLINES_BEFORE_QUIET) state.copy(declines = declines)
        else state.copy(declines = 0, quietThrough = today.plusDays(QUIET_DAYS).toString())
    }

    /** A share went through. */
    fun completed(state: ShareState): ShareState = state.copy(declines = 0)

    private fun blocked(state: ShareState, c: Context): Boolean {
        if (!c.enabled || c.paywallShownToday || c.ratingAskedToday) return true
        // Never on the install day or the day after.
        if (!c.today.isAfter(c.installDay.plusDays(1))) return true
        if (state.askedOn(c.today)) return true
        if (state.asked.count { recent(it, c.today) } >= PER_WEEK) return true
        val quiet = state.quietThrough?.let(LocalDates::parse)
        return quiet != null && !c.today.isAfter(quiet)
    }

    private fun eligible(candidate: ShareCandidate, state: ShareState, today: LocalDate): Boolean {
        if (candidate.moment.once) return candidate.key !in state.used
        val last = state.last[candidate.moment.raw]?.let(LocalDates::parse) ?: return true
        return !today.isBefore(last.plusDays(TYPE_COOLDOWN_DAYS))
    }

    /** Within the last 7 days, today included. */
    private fun recent(day: String, today: LocalDate): Boolean = LocalDates.parse(day)?.isAfter(today.minusDays(7)) == true
}

/** Titles, share texts, the milestone card's lines and the tagged link (§2.4–2.6). */
object ShareTexts {
    /** What is being learned, as the share and campaign texts name it; "Almanca" only for who learns just that. */
    @Volatile var language = com.enesseval.kilitkelime.core.model.Languages.english
    val languageName: String get() = language.name

    val CARD_LINE get() = "Kilit ekranında $languageName · @kilitkelime"
    const val SUBTITLE = "Bir arkadaşına göster, o da kilit ekranında öğrensin."
    private const val PAGE = "https://enesseval.github.io/kelime/indir.html"

    /** The learner's invite code (§3); every link carries it once the server has given one. */
    @Volatile var inviteCode: String? = null

    /** `k` keeps only a–z, at most 16 letters ("listDone" → "listdone"); `r` is the invite code. */
    fun link(source: String, platform: String = "android", code: String? = inviteCode): String =
        "$PAGE?k=${source.lowercase(java.util.Locale.ROOT).filter { it in 'a'..'z' }.take(16)}" +
            (code?.let { "&r=$it" } ?: "") + "&p=$platform"

    /** The invitation alone, for manual shares. */
    fun invite(source: String): String = "Kilit Kelime ile kilit ekranında her gün $languageName: ${link(source)}"

    fun title(c: ShareCandidate): String = when (c.moment) {
        ShareMoment.STREAK -> "${c.value} günlük seri!"
        ShareMoment.LIST_DONE -> "${c.name} listesini bitirdin"
        ShareMoment.EXAM -> "${c.name} listesinden ${c.value} kelime"
        ShareMoment.WORDS -> "${c.value} kelimeye ulaştın"
        ShareMoment.WEEKLY -> "Bu hafta ${c.value} kelime öğrendin"
        ShareMoment.PUZZLE -> "İpucusuz çözdün · ${c.name}"
        ShareMoment.ROUND -> "${c.value}/${c.value}, hepsi doğru"
    }

    fun summary(c: ShareCandidate): String = when (c.moment) {
        ShareMoment.STREAK -> "${c.value} gündür her gün $languageName çalışıyorum."
        ShareMoment.LIST_DONE -> "${c.name} listemdeki ${c.value} kelimenin hepsini öğrendim."
        ShareMoment.EXAM -> "${c.name} listesinden ${c.value} kelime öğrendim."
        ShareMoment.WORDS -> "${c.value} $languageName kelime öğrendim."
        ShareMoment.WEEKLY -> "Bu hafta ${c.value} yeni $languageName kelime öğrendim."
        ShareMoment.PUZZLE -> "Günün bulmacasını ipucusuz çözdüm."
        ShareMoment.ROUND -> "${c.value} kelimelik turu hatasız bitirdim."
    }

    fun text(c: ShareCandidate): String = "${summary(c)} ${invite(c.moment.raw)}"

    data class Milestone(val label: String, val number: Int, val line: String)

    /** The "Kilometre taşı" card; null for the moments that use another card. */
    fun milestone(c: ShareCandidate): Milestone? = when (c.moment) {
        ShareMoment.STREAK -> Milestone("SERİ", c.value, "gün üst üste")
        ShareMoment.WORDS -> Milestone("KELİME", c.value, "kelime öğrendim")
        ShareMoment.EXAM -> Milestone(c.name, c.value, "${c.name} kelimesi öğrendim")
        ShareMoment.LIST_DONE -> Milestone("LİSTE", c.value, "${if (c.name.length > 24) c.name.take(24).trimEnd() + "…" else c.name} tamam")
        else -> null
    }

    /** `share.completed`'s `target` from the chosen app (the chooser's component). */
    fun target(packageName: String, className: String = ""): String = when {
        packageName == "com.instagram.android" -> "instagram"
        packageName.startsWith("com.whatsapp") -> "whatsapp"
        packageName == "com.twitter.android" -> "x"
        packageName.startsWith("org.telegram.") || packageName == "org.thunderdog.challegram" -> "telegram"
        packageName in MESSAGES -> "messages"
        className.contains("Copy", ignoreCase = true) || className.contains("Clipboard", ignoreCase = true) -> "copy"
        packageName in SAVE -> "save"
        else -> "other"
    }

    private val MESSAGES = setOf("com.google.android.apps.messaging", "com.samsung.android.messaging", "com.android.mms", "com.android.messaging")
    private val SAVE = setOf("com.google.android.apps.photos", "com.google.android.apps.docs", "com.google.android.apps.nbu.files", "com.sec.android.app.myfiles")

    /** Play's install referrer ("utm_source=…&utm_campaign=…"); null without a campaign. */
    fun referrer(value: String): Map<String, String>? {
        val pairs = value.split("&").mapNotNull { part ->
            val i = part.indexOf('=')
            if (i <= 0) null else part.substring(0, i) to java.net.URLDecoder.decode(part.substring(i + 1), "UTF-8")
        }.toMap()
        val campaign = pairs["utm_campaign"]?.takeIf { it.isNotBlank() } ?: return null
        return mapOf("source" to (pairs["utm_source"] ?: ""), "campaign" to campaign)
    }
}
