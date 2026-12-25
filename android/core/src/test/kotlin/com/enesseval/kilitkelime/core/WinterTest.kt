package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.model.SnowSweep
import com.enesseval.kilitkelime.core.model.SnowSweep.Gesture
import com.enesseval.kilitkelime.core.model.WinterTheme
import java.time.LocalDate
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/SYNC.md, 1.4.4 §5 and §6. */
class WinterTest {
    private fun day(text: String) = LocalDate.parse(text)

    @Test fun season() {
        assertFalse(WinterTheme.season(day("2026-11-30")))
        assertTrue(WinterTheme.season(day("2026-12-01")))
        assertTrue(WinterTheme.season(day("2027-01-15")))
        assertTrue(WinterTheme.season(day("2027-02-28")))
        assertFalse(WinterTheme.season(day("2027-03-01")))
        assertFalse(WinterTheme.season(day("2028-02-29")))
    }

    @Test fun untilChosenItFollowsThePhone() {
        val winter = day("2026-12-26")
        assertTrue(WinterTheme.active(winter, null, phoneDark = true))
        assertFalse(WinterTheme.active(winter, null, phoneDark = false))
    }

    @Test fun theChoiceWinsInSeasonOnly() {
        val winter = day("2026-12-26")
        assertTrue(WinterTheme.active(winter, true, phoneDark = false))
        assertFalse(WinterTheme.active(winter, false, phoneDark = true))
        assertFalse(WinterTheme.active(day("2027-03-01"), true, phoneDark = false))
    }

    @Test fun offerOnlyOnceToALightPhoneAndAfterTheReminder() {
        val winter = day("2026-12-26")
        assertTrue(WinterTheme.offers(winter, null, phoneDark = false, closed = false, promptToday = false))
        assertFalse(WinterTheme.offers(winter, null, phoneDark = true, closed = false, promptToday = false))
        assertFalse(WinterTheme.offers(winter, true, phoneDark = false, closed = false, promptToday = false))
        assertFalse(WinterTheme.offers(winter, false, phoneDark = false, closed = false, promptToday = false))
        assertFalse(WinterTheme.offers(winter, null, phoneDark = false, closed = true, promptToday = false))
        assertFalse(WinterTheme.offers(winter, null, phoneDark = false, closed = false, promptToday = true))
        assertFalse(WinterTheme.offers(day("2027-03-01"), null, phoneDark = false, closed = false, promptToday = false))
    }

    @Test fun tapScrollAndSweepAreToldApart() {
        assertEquals(Gesture.UNDECIDED, SnowSweep.gesture(3f, 4f, 16f))
        assertEquals(Gesture.SWEEP, SnowSweep.gesture(20f, 5f, 16f))
        assertEquals(Gesture.SWEEP, SnowSweep.gesture(-20f, -5f, 16f))
        assertEquals(Gesture.SCROLL, SnowSweep.gesture(5f, 20f, 16f))
        assertEquals(Gesture.SCROLL, SnowSweep.gesture(15f, -15f, 16f))
    }

    @Test fun sweeping() {
        val pieces = (0 until 100).map { it * 4f to 0f }
        val first = SnowSweep.touched(pieces, 0f, 0f, 0f, 0f, 22f)
        assertEquals((0..5).toSet(), first)
        // A fast finger misses nothing between two points.
        assertEquals((0..30).toSet(), SnowSweep.touched(pieces, 0f, 0f, 100f, 0f, 22f))
        assertTrue(SnowSweep.touched(pieces, 0f, 80f, 400f, 80f, 22f).isEmpty())
    }

    @Test fun theRestFallsAtSixtyPercent() {
        val levels = FloatArray(100) { 1f }
        assertEquals(59, SnowSweep.erase(levels, (0 until 59).toSet()).size)
        assertEquals(41, levels.count { it == 1f })
        assertEquals(41, SnowSweep.erase(levels, setOf(59)).size)
        assertTrue(levels.all { it == 0f })
    }

    @Test fun sweptSnowGathersAgainAndStopsAtWhole() {
        val levels = floatArrayOf(0f, 1f)
        assertTrue(SnowSweep.refill(levels, SnowSweep.FILL_MS / 2))
        assertEquals(0.5f, levels[0], 0.001f)
        assertFalse(SnowSweep.refill(levels, SnowSweep.FILL_MS))
        assertEquals(1f, levels[0], 0f)
        assertEquals(1f, levels[1], 0f)
        assertEquals(3_000L, SnowSweep.REFILL_DELAY_MS)
        assertEquals(20_000L, SnowSweep.FILL_MS)
    }

    @Test fun sweptSnowCanBeSweptAgainWhileFilling() {
        val levels = FloatArray(10) { 1f }
        SnowSweep.erase(levels, setOf(0))
        SnowSweep.refill(levels, 2_000)
        assertEquals(setOf(0), SnowSweep.erase(levels, setOf(0)))
    }
}
