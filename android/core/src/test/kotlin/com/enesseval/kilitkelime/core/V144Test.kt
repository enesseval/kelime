package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.garden.Garden
import com.enesseval.kilitkelime.core.garden.GardenLayout
import com.enesseval.kilitkelime.core.garden.Plant
import com.enesseval.kilitkelime.core.garden.PlantStage
import com.enesseval.kilitkelime.core.model.Campaign
import com.enesseval.kilitkelime.core.model.LockFlower
import com.enesseval.kilitkelime.core.model.WidgetPrompt
import java.time.Instant
import java.time.LocalDate
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/SYNC.md, "2026-12-25 · 1.4.4 ekleri". */
class V144Test {
    private val metadata = mapOf("campaign" to "newyear", "ends" to "2027-01-07T23:59:00+03:00", "lifetime_was" to "699,99 TL")
    private val campaign = Campaign.parse(metadata, Instant.parse("2026-12-25T12:00:00Z"))!!
    private fun day(text: String) = LocalDate.parse(text)

    @Test fun campaignCard() {
        assertEquals("Son 14 gün", campaign.daysLeftLine(day("2026-12-25")))
        assertEquals("Son 2 gün", campaign.daysLeftLine(day("2027-01-06")))
        assertEquals("Bugün son gün", campaign.daysLeftLine(day("2027-01-07")))
        assertNull(Campaign.parse(metadata, Instant.parse("2027-01-08T09:00:00Z")))
        assertEquals("7 Ocak'a kadar", campaign.until)
        assertFalse(campaign.bannerVisible(day("2026-12-25"), null, lifetimeOwner = true))
        assertEquals("699,99 TL", campaign.was(499_990_000))
        assertNull(campaign.was(699_990_000))
        assertNull(campaign.was(14_990_000, "USD"))
    }

    private val start = day("2026-12-25")
    private fun visible(today: LocalDate, state: WidgetPrompt.State, widget: Boolean = false, onboarded: Boolean = true) =
        WidgetPrompt.visible(today, state, onboarded, widget)

    @Test fun promptOnTwoDays() {
        var state = WidgetPrompt.State()
        assertTrue(visible(start, state))
        state = WidgetPrompt.shown(start, state)
        assertTrue(visible(start, state))
        assertFalse(visible(start.plusDays(1), state))
        assertTrue(visible(start.plusDays(2), state))
        state = WidgetPrompt.shown(start.plusDays(2), state)
        assertTrue(visible(start.plusDays(2), state))
        assertFalse(visible(start.plusDays(3), state))
        assertFalse(visible(start.plusDays(30), state))
    }

    @Test fun promptSecondDayIsTheFirstOpeningAfterTwo() {
        val state = WidgetPrompt.shown(start, WidgetPrompt.State())
        assertTrue(visible(start.plusDays(9), state))
    }

    @Test fun promptClosedAddedOrNotNeeded() {
        val closed = WidgetPrompt.shown(start, WidgetPrompt.State()).copy(dismissed = start)
        assertFalse(visible(start, closed))
        assertTrue(visible(start.plusDays(2), closed))
        assertFalse(visible(start.plusDays(2), closed.copy(added = true)))
        assertFalse(visible(start, WidgetPrompt.State(), widget = true))
        assertFalse(visible(start, WidgetPrompt.State(), onboarded = false))
    }

    @Test fun flowerOnce() {
        assertFalse(LockFlower.earns(earned = false, hasWidget = false))
        assertTrue(LockFlower.earns(earned = false, hasWidget = true))
        assertFalse(LockFlower.earns(earned = true, hasWidget = true))
    }

    @Test fun flowerTakesTheFirstSlotAndIsNotCounted() {
        val plants = (1..30).map { Plant("c$it", "w$it", PlantStage.FLOWER, thirsty = it == 1, lastAnswered = null) }
        val slots = GardenLayout.slots(plants, lockFlower = true)
        assertNull(slots.first())
        assertEquals(plants, slots.drop(1))
        assertEquals(plants, GardenLayout.slots(plants, lockFlower = false))
        // Counts come from the plants alone.
        assertEquals("30 bitki · 1 susamış", Garden.countLine(plants))
        // Empty garden: just the flower. Share image: the same limit, the flower first.
        assertEquals(listOf(null), GardenLayout.slots(emptyList<Plant>(), lockFlower = true))
        assertEquals(25, slots.take(GardenLayout.COLUMNS * 5).size)
        assertNull(slots.take(25).first())
    }
}
