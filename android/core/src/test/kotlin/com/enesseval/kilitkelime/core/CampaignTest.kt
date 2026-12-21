package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.model.Campaign
import com.enesseval.kilitkelime.core.model.Campaign.Kind
import com.enesseval.kilitkelime.core.model.FirstYear
import java.time.Instant
import java.time.LocalDate
import java.time.LocalDateTime
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The new year campaign, docs/V1_4_3_PLAN.md §7. */
class CampaignTest {
    private val metadata = mapOf(
        "campaign" to "newyear", "ends" to "2027-01-07T23:59:00+03:00", "lifetime_was" to "599,99 TL", "yearly_after" to "249,99 TL",
    )
    private val now = Instant.parse("2026-12-21T12:00:00Z")
    private val campaign = Campaign.parse(metadata, now)!!
    private fun day(text: String) = LocalDate.parse(text)
    private fun at(text: String) = LocalDateTime.parse(text)

    @Test fun nothingWithoutMetadataOrAfterTheEnd() {
        assertNull(Campaign.parse(emptyMap(), now))
        assertNull(Campaign.parse(metadata, Instant.parse("2027-01-07T21:00:00Z")))
    }

    @Test fun banner() {
        val closed = day("2026-12-21")
        assertTrue(campaign.bannerVisible(closed, null, false))
        assertFalse(campaign.bannerVisible(day("2026-12-24"), closed, false))
        assertTrue(campaign.bannerVisible(day("2026-12-25"), closed, false))
        assertTrue(campaign.bannerVisible(day("2027-01-06"), day("2027-01-05"), false))
        assertFalse(campaign.bannerVisible(day("2027-01-07"), day("2027-01-06"), false))
        // A monthly subscriber sees it, a lifetime owner does not.
        assertFalse(campaign.bannerVisible(closed, null, true))
        assertEquals("Ömür boyu Pro 399,99 TL (599,99 TL yerine) · 7 Ocak'a kadar", campaign.bannerLine("399,99 TL", campaign.was(399_990_000), closed))
        assertEquals("Ömür boyu Pro 399,99 TL · bugün son gün", campaign.bannerLine("399,99 TL", "599,99 TL", day("2027-01-07")))
        assertEquals("Yılbaşına özel · 7 Ocak'a kadar", campaign.paywallStrip)
        assertEquals(33, campaign.discount(399_990_000))
    }

    @Test fun noOldPriceWithoutARealDiscount() {
        for (micros in listOf(599_990_000L, 699_990_000L)) {
            assertNull(campaign.was(micros))
            assertNull(campaign.discount(micros))
        }
        assertNull(campaign.was(14_990_000, "USD"))
        assertNull(campaign.discount(14_990_000, "USD"))
        assertEquals("Ömür boyu Pro 599,99 TL · 7 Ocak'a kadar", campaign.bannerLine("599,99 TL", null, day("2026-12-21")))
        assertEquals("Yılbaşına özel ömür boyu Pro 599,99 TL. Teklif 7 Ocak'ta bitiyor.", campaign.body(Kind.START, "599,99 TL", null))
    }

    @Test fun firstYearTexts() {
        assertEquals("İlk yıl 179,99 TL, sonra yılda 249,99 TL", FirstYear.note("179,99 TL", "249,99 TL"))
        assertEquals("Yıllık Pro'yu al", FirstYear.BUTTON)
    }

    @Test fun notificationTimes() {
        assertEquals(Campaign.Plan(Kind.START, at("2027-01-06T12:00")), campaign.notifications(at("2026-12-21T15:00"), false, false))
        assertEquals(Campaign.Plan(next = at("2026-12-22T12:00")), campaign.notifications(at("2026-12-21T22:00"), false, false))
        assertEquals(Campaign.Plan(next = at("2026-12-21T12:00")), campaign.notifications(at("2026-12-21T07:00"), false, false))
        assertEquals(Campaign.Plan(next = at("2027-01-06T12:00")), campaign.notifications(at("2026-12-22T15:00"), true, false))
        // Both would be on 6 January: only the last-day one.
        assertEquals(Campaign.Plan(next = at("2027-01-06T12:00"), skipStart = true), campaign.notifications(at("2027-01-06T10:00"), false, false))
        assertEquals(Campaign.Plan(Kind.LAST_DAY, skipStart = true), campaign.notifications(at("2027-01-06T13:00"), false, false))
        assertEquals(Campaign.Plan(), campaign.notifications(at("2027-01-06T13:00"), true, true))
        assertEquals("Ömür boyu Pro'yu 399,99 TL'ye almak için yarına kadar vaktin var.", campaign.body(Kind.LAST_DAY, "399,99 TL", "599,99 TL"))
        assertEquals("Yılbaşına özel ömür boyu Pro 599,99 TL yerine 399,99 TL. Teklif 7 Ocak'ta bitiyor.", campaign.body(Kind.START, "399,99 TL", "599,99 TL"))
    }
}
