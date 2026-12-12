package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.OnboardingChoices
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.model.WhatsNew
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/V1_4_PLAN.md §10. */
class WhatsNewTest {
    @Test fun anUpdatingLearnerSeesItOnce() {
        val db = TestSupport.database()
        Settings.setBool(db, SettingKey.ONBOARDING_DONE, true) // finished the intro in 1.3.1
        assertTrue(WhatsNew.due(db))
        WhatsNew.markSeen(db)
        assertFalse(WhatsNew.due(db))
        assertEquals("1.4.0", Settings.string(db, SettingKey.WHATS_NEW_SEEN))
    }

    @Test fun itWaitsWhileTheTrialEndPageIsDue() {
        val db = TestSupport.database()
        Settings.setBool(db, SettingKey.ONBOARDING_DONE, true)
        assertFalse(WhatsNew.shouldOpen(db, trialSummaryDue = true))
        assertTrue(WhatsNew.shouldOpen(db, trialSummaryDue = false))
        assertTrue(WhatsNew.due(db)) // not marked seen while it waited
    }

    @Test fun aNewInstallNeverSeesIt() {
        val db = TestSupport.bundled()
        assertFalse(WhatsNew.due(db)) // intro not finished yet
        OnboardingChoices(CEFRLevel.A1, null).save(db)
        assertFalse(WhatsNew.due(db))
    }

    @Test fun theFirstPageTextFollowsTheNumberOfPlants() {
        assertEquals("Artık bir bahçen var" to "Bugüne kadar çalıştığın 12 kelimenin her biri bir bitki oldu.", WhatsNew.firstPage(12))
        assertEquals("Artık bir bahçen var" to "Bugüne kadar çalıştığın kelime ilk bitkin oldu.", WhatsNew.firstPage(1))
        assertEquals("Her kelime bir bitki" to "Çalıştığın kelimeler bahçende büyür. İlk tohumun için bir kelime çalışman yeter.", WhatsNew.firstPage(0))
    }
}
