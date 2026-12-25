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

    @Test fun toggleOff() {
        assertTrue(WinterTheme.active(day("2026-12-25"), enabled = true))
        assertFalse(WinterTheme.active(day("2026-12-25"), enabled = false))
        assertFalse(WinterTheme.active(day("2026-06-01"), enabled = true))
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
        assertEquals(59, SnowSweep.gone(100, emptySet(), (0 until 59).toSet()).size)
        assertEquals(100, SnowSweep.gone(100, (0 until 59).toSet(), setOf(59)).size)
    }
}
