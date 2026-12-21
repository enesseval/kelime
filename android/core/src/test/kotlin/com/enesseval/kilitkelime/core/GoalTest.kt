package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.dates.AppClock
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.ExamCountdown
import com.enesseval.kilitkelime.core.model.Goal
import com.enesseval.kilitkelime.core.model.HeardFrom
import com.enesseval.kilitkelime.core.model.OnboardingChoices
import com.enesseval.kilitkelime.core.model.PaywallSignals
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import java.time.LocalDate
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Goal picker and "Nereden duydun?", docs/V1_4_3_PLAN.md §4.5 and §5. */
class GoalTest {
    private val db = TestSupport.bundled()
    private val clock = AppClock.fixed(java.time.Instant.parse("2026-12-21T12:00:00Z"), java.time.ZoneId.of("Europe/Istanbul"))
    private val today get() = clock.today

    @Test fun onboardingWritesTheExamSettings() {
        assertEquals(LocalDate.of(2027, 3, 28), Goal.defaultDate(DeckID.YDS, today))
        assertNull(Goal.defaultDate(DeckID.IELTS, today))
        OnboardingChoices(goal = DeckID.YDS, examDate = Goal.defaultDate(DeckID.YDS, today)).save(db)
        assertEquals(DeckID.YDS to LocalDate.of(2027, 3, 28), ExamCountdown.load(db))
        assertFalse(Goal.askOnToday(db, today))
        OnboardingChoices().save(db)
        assertNull(ExamCountdown.load(db))
        assertNull(Goal.current(db, today))
    }

    @Test fun examWithoutADate() {
        Goal.save(DeckID.YOKDIL, null, db)
        assertNull(ExamCountdown.load(db))
        val card = Goal.today(db, clock)!!
        assertEquals("YÖKDİL listesi", card.title)
        assertNull(card.plan)
        assertEquals("Listede ${card.total} kelime · öğrendiğin 0", card.line)
        assertEquals(mapOf("goal" to "yokdil", "date" to "none", "source" to "onboarding"), Goal.signal(DeckID.YOKDIL, null, "onboarding"))
    }

    @Test fun oldUserCardOnlyOnce() {
        OnboardingChoices().save(db)
        // As finished before 1.4.3: nothing was asked.
        com.enesseval.kilitkelime.core.model.Settings.set(db, com.enesseval.kilitkelime.core.model.SettingKey.GOAL_ASKED, null)
        assertTrue(Goal.askOnToday(db, today))
        Goal.save(DeckID.IELTS, today.plusDays(10), db)
        assertFalse(Goal.askOnToday(db, today))
        Goal.save(null, null, db)
        Goal.asked(db)
        assertFalse(Goal.askOnToday(db, today))
    }

    @Test fun cardForEveryoneUntilTheExamDayPasses() {
        Goal.save(DeckID.YDS, today.plusDays(3), db)
        // Pro is not asked: the locked daily-plan line is the screen's.
        val card = Goal.today(db, clock)!!
        assertEquals("YDS'ye 3 gün", card.title)
        assertTrue(card.total > 0)
        Goal.save(DeckID.YDS, today.minusDays(1), db)
        assertNull(Goal.today(db, clock))
        assertNull(Goal.current(db, today))
    }

    @Test fun heardFromIsKeptAndTagged() {
        assertNull(HeardFrom.load(db))
        HeardFrom.save(HeardFrom.TIKTOK, db)
        val purchase = PaywallSignals.purchase(false, "pro_yearly", PaywallTrigger.BASE)
        assertEquals("tiktok", HeardFrom.tag("Usage.purchase", purchase, HeardFrom.load(db))["heardFrom"])
        assertNull(HeardFrom.tag("garden.opened", emptyMap(), "tiktok")["heardFrom"])
        HeardFrom.save(HeardFrom.SKIPPED, db)
        assertEquals("skipped", HeardFrom.load(db))
        assertEquals(listOf("Instagram", "TikTok", "Google Play'de arama", "Arkadaşım önerdi", "Öğretmen ya da kurs", "YouTube", "Diğer"), HeardFrom.entries.mapNotNull { it.label })
    }
}
