package com.enesseval.kilitkelime.core.model

import java.time.LocalDate
import kotlin.math.abs
import kotlin.math.hypot

/** The light winter look (docs/SYNC.md, 2026-12-25 §6): 1 December to 28 February by the device's date. */
object WinterTheme {
    const val TOGGLE = "Kış teması"
    const val TOGGLE_DETAIL = "Karlı kartlar ve kar yağışı. Açıkken uygulama koyu görünür."
    const val OFFER_TITLE = "Kış teması geldi"
    const val OFFER_TEXT = "Kartlara kar yağsın mı? Açınca uygulama koyu görünür, Profil'den kapatabilirsin."
    const val OFFER_BUTTON = "Aç"

    fun season(date: LocalDate): Boolean =
        date.monthValue == 12 || date.monthValue == 1 || (date.monthValue == 2 && date.dayOfMonth <= 28)

    /** The switch: what the user chose, and until then whether the phone is dark, so no screen darkens by itself. */
    fun chosen(choice: Boolean?, phoneDark: Boolean): Boolean = choice ?: phoneDark

    /** The winter look is on: the app is shown dark, and the snow is there. */
    fun active(date: LocalDate, choice: Boolean?, phoneDark: Boolean): Boolean = season(date) && chosen(choice, phoneDark)

    /** The one-time card for a light phone; [promptToday] is the widget reminder, which goes first. */
    fun offers(date: LocalDate, choice: Boolean?, phoneDark: Boolean, closed: Boolean, promptToday: Boolean): Boolean =
        season(date) && choice == null && !phoneDark && !closed && !promptToday
}

/** Sweeping the snow off the campaign card (§5). */
object SnowSweep {
    const val RADIUS_DP = 22f
    /** Once this share of a region is gone, the rest falls by itself. */
    const val FALL_SHARE = 0.6
    /** A piece under this height (of its full one) counts as gone. */
    const val GONE_BELOW = 0.25f
    /** The snow gathers again this long after the last sweep, and takes this long to be whole. */
    const val REFILL_DELAY_MS = 3_000L
    const val FILL_MS = 20_000L
    const val HAPTIC_GAP_MS = 167L

    enum class Gesture { UNDECIDED, SWEEP, SCROLL }

    /** What a finger that moved ([dx], [dy]) from where it went down is doing; under [slop] it is still a tap. */
    fun gesture(dx: Float, dy: Float, slop: Float): Gesture = when {
        hypot(dx, dy) <= slop -> Gesture.UNDECIDED
        abs(dx) > abs(dy) -> Gesture.SWEEP
        else -> Gesture.SCROLL
    }

    /** The pieces (by index, each a point) within [radius] of the finger's way from ([ax], [ay]) to ([bx], [by]). */
    fun touched(pieces: List<Pair<Float, Float>>, ax: Float, ay: Float, bx: Float, by: Float, radius: Float): Set<Int> {
        val vx = bx - ax
        val vy = by - ay
        val length = vx * vx + vy * vy
        return pieces.indices.filterTo(mutableSetOf()) { i ->
            val (x, y) = pieces[i]
            val t = if (length == 0f) 0f else (((x - ax) * vx + (y - ay) * vy) / length).coerceIn(0f, 1f)
            hypot(x - ax - vx * t, y - ay - vy * t) <= radius
        }
    }

    /**
     * Sweeps [touched] off a region whose pieces stand at [levels] (1 is whole). Returns the pieces that fell
     * now: the touched ones, and all of them once [FALL_SHARE] are gone.
     */
    fun erase(levels: FloatArray, touched: Set<Int>): Set<Int> {
        val fell = touched.filterTo(mutableSetOf()) { levels[it] > 0f }
        if (fell.isEmpty()) return fell
        fell.forEach { levels[it] = 0f }
        if (levels.count { it < GONE_BELOW } >= levels.size * FALL_SHARE) {
            for (i in levels.indices) if (levels[i] > 0f) { fell += i; levels[i] = 0f }
        }
        return fell
    }

    /** [ms] more of snowfall; never above whole. True while something is still short. */
    fun refill(levels: FloatArray, ms: Long): Boolean {
        for (i in levels.indices) levels[i] = minOf(1f, levels[i] + ms.toFloat() / FILL_MS)
        return levels.any { it < 1f }
    }
}
