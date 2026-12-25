package com.enesseval.kilitkelime.core.model

import java.time.LocalDate
import kotlin.math.abs
import kotlin.math.hypot

/** The light winter look (docs/SYNC.md, 2026-12-25 §6): 1 December to 28 February by the device's date. */
object WinterTheme {
    const val TOGGLE = "Kış teması"
    const val TOGGLE_DETAIL = "Kar yağışı ve karlı kartlar"

    fun season(date: LocalDate): Boolean =
        date.monthValue == 12 || date.monthValue == 1 || (date.monthValue == 2 && date.dayOfMonth <= 28)

    fun active(date: LocalDate, enabled: Boolean): Boolean = enabled && season(date)
}

/** Sweeping the snow off the campaign card (§5). */
object SnowSweep {
    const val RADIUS_DP = 22f
    /** Once this share of a region is gone, the rest falls by itself. */
    const val FALL_SHARE = 0.6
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

    /** What is gone after [touched]: everything once [FALL_SHARE] of the region's [count] pieces are. */
    fun gone(count: Int, before: Set<Int>, touched: Set<Int>): Set<Int> {
        val now = before + touched
        return if (count > 0 && now.size >= count * FALL_SHARE) (0 until count).toSet() else now
    }
}
