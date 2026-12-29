package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.content.LanguageImporter
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.learning.Extra
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.core.model.FreeTrial
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.model.PaywallText
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.model.WhatsNew
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/V1_5_PLAN.md §10: no trial for new installs, the third day's offer, seen words stay open. */
class TrialEndsTest {
    private val hour = 3_600_000L
    private val t0 = 1_800_000_000_000L

    @After fun english() {
        com.enesseval.kilitkelime.core.review.ShareTexts.language = Languages.english
    }

    private fun answered(db: SqlDb, card: String, at: Long) = db.execute(
        "INSERT INTO review_log (card_id, answered_on, answered_at, source, correct) VALUES (?, '2027-01-01', ?, 'quickReview', 1)",
        listOf(card, at),
    )

    @Test fun aNewInstallHasNoTrialAndIsOfferedProOnceOnTheThirdDay() {
        val db = TestSupport.database()
        FreeTrial.noteFirstOpen(db, t0)
        FreeTrial.noteFirstOpen(db, t0 + 90 * hour)
        assertFalse(FreeTrial.isPro(db, t0 + hour))
        assertFalse(FreeTrial.status(db, t0 + hour).started)
        assertNull(FreeTrial.endsAt(db))
        answered(db, "a", t0 + hour)
        answered(db, "b", t0 + 2 * hour)
        answered(db, "b", t0 + 3 * hour)
        answered(db, "later", t0 + 80 * hour)
        assertFalse(FreeTrial.summaryDue(db, t0 + 71 * hour))
        assertTrue(FreeTrial.summaryDue(db, t0 + 90 * hour))
        val clock = com.enesseval.kilitkelime.core.dates.AppClock.fixed(java.time.Instant.ofEpochMilli(t0 + 90 * hour), java.time.ZoneOffset.UTC)
        assertEquals("3 günde 2 kelime çalıştın.", FreeTrial.summary(db, clock).title)
        FreeTrial.markSummaryShown(db)
        assertFalse(FreeTrial.summaryDue(db, t0 + 100 * hour))
    }

    @Test fun noWordInThreeDaysMeansNoOfferAndABuyerGetsNone() {
        val db = TestSupport.database()
        FreeTrial.noteFirstOpen(db, t0)
        answered(db, "late", t0 + 80 * hour)
        assertFalse(FreeTrial.summaryDue(db, t0 + 90 * hour))
        answered(db, "a", t0 + hour)
        Settings.setBool(db, SettingKey.PURCHASED, true)
        assertFalse(FreeTrial.summaryDue(db, t0 + 90 * hour))
    }

    @Test fun anInstallFromBeforeKeepsItsTrialAndIsNotNew() {
        val db = TestSupport.database()
        FreeTrial.startIfNeeded(db, t0)
        Settings.setBool(db, SettingKey.ONBOARDING_DONE, true)
        FreeTrial.noteFirstOpen(db, t0 + hour)
        assertNull(Settings.string(db, SettingKey.FIRST_OPEN))
        assertTrue(FreeTrial.isPro(db, t0 + 2 * hour))
        // Past the intro with no trial at all: not a new install either.
        val old = TestSupport.database()
        Settings.setBool(old, SettingKey.ONBOARDING_DONE, true)
        FreeTrial.noteFirstOpen(old, t0)
        answered(old, "a", t0 + hour)
        assertFalse(FreeTrial.summaryDue(old, t0 + 90 * hour))
    }

    @Test fun seenWordsAreNotCountedAsLocked() {
        val db = TestSupport.database()
        val cards = (0 until 6).joinToString(",") { i ->
            """{"id":"de-$i","word":"wort$i","pos":"v","level":"A1","tr":["anlam$i"],"example_en":"Aa wort$i bb.","example_tr":"Cümle."}"""
        }
        LanguageImporter.importIfNeeded(Languages.german, """{"contentVersion":1,"freeCount":2,"cards":[$cards]}""", db)
        Learning.set(setOf("de"), db)
        for (id in listOf("de-0", "de-1", "de-4")) db.execute("INSERT INTO card_state (card_id, state, times_shown) VALUES (?, 'struggling', 1)", listOf(id))
        assertEquals(listOf(false, false, true, true, false, true), Extra.items(db, "de").map { it.locked })
        assertEquals(3, Extra.limitCard(db, "de"))
    }

    /** With no free days in the store, no screen speaks of a trial or of trying free. */
    @Test fun withoutAnOfferNothingSaysTrial() {
        val one = PaywallText.Words(listOf(Languages.german to 575))
        val two = PaywallText.Words(listOf(Languages.german to 575, Languages.german.copy(code = "xx", name = "Uydurmaca") to 25))
        val texts = mutableListOf<String>()
        for (trigger in PaywallTrigger.entries) {
            for (words in listOf(PaywallText.Words(), one, two, one.copy(english = false), two.copy(english = false))) {
                texts += PaywallText.headline(trigger, words)
                texts += PaywallText.subtitle(trigger, words).orEmpty()
                texts += PaywallText.bullets(trigger, words)
            }
        }
        for (plan in PaywallText.Plan.entries) {
            texts += PaywallText.billing(plan, "₺1", false)
            texts += PaywallText.legal(plan, false)
        }
        texts += listOf(PaywallText.DAY3_SUBTITLE, PaywallText.DAY3_FREE, PaywallText.DAY3_PRO)
        texts += PaywallText.day3Button(false)
        texts += PaywallText.day3Price(false, "₺1", "₺1")
        texts += FreeTrial.Summary(0, 0, 0, null, studiedWords = 4).title
        for (languages in listOf(listOf(Languages.german), listOf(Languages.german, Languages.german))) {
            val page = WhatsNew.languagesPage(languages)
            texts += listOf(page.title, page.text, page.button)
        }
        for (banned in listOf("deneme", "Deneme", "ücretsiz dene", "kapandı")) {
            assertEquals(banned, emptyList<String>(), texts.filter { banned in it })
        }
    }
}
