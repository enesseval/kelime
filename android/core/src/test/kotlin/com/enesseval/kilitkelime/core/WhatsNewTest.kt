package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.content.LanguageImporter
import com.enesseval.kilitkelime.core.db.Migrations
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.model.OnboardingChoices
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.model.WhatsNew
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.sql.DriverManager
import java.time.LocalDate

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
        assertFalse(WhatsNew.languagesDue(db, LocalDate.of(2027, 1, 5)))
    }

    @Test fun theLanguagesPageNeedsTheirWordsAndEndsWithFebruary() {
        val db = TestSupport.database()
        val today = LocalDate.of(2027, 1, 5)
        Settings.setBool(db, SettingKey.ONBOARDING_DONE, true)
        assertFalse(WhatsNew.languagesDue(db, today)) // a build without the file says nothing
        db.execute("INSERT INTO card (id, word, pos, level, tr, example_en, example_tr, lang) VALUES ('de-a1-x','x','n','A1','[\"y\"]','','','de')")
        assertTrue(WhatsNew.languagesDue(db, today))
        assertTrue(WhatsNew.languagesDue(db, LocalDate.of(2027, 2, 28)))
        assertFalse(WhatsNew.languagesDue(db, LocalDate.of(2027, 3, 1)))
        WhatsNew.markSeen(db)
        assertFalse(WhatsNew.languagesDue(db, today))
        assertFalse(WhatsNew.due(db)) // the 1.4.0 pages are not shown after it
    }

    /** A database as 1.4.4 left it (schema 8, its "Yenilikler" seen), updated, with the new language files in. */
    @Test fun anUpdateFrom144SeesTheLanguagesPageOnce() {
        val db = JdbcSqlDb(DriverManager.getConnection("jdbc:sqlite::memory:"))
        Migrations.migrate(db, 0, 8)
        Settings.setBool(db, SettingKey.ONBOARDING_DONE, true)
        Settings.set(db, SettingKey.WHATS_NEW_SEEN, WhatsNew.VERSION)
        Migrations.migrate(db)
        LanguageImporter.importIfNeeded(
            Languages.german,
            """{"contentVersion":1,"cards":[{"id":"de-0","word":"xko","pos":"v","level":"A1","tr":["anlam"],"example_en":"Aa xko.","example_tr":"Cümle."}]}""",
            db,
        )
        val today = LocalDate.of(2027, 1, 10)
        assertTrue(WhatsNew.languagesDue(db, today))
        WhatsNew.markSeen(db)
        assertFalse(WhatsNew.languagesDue(db, today))
    }

    @Test fun theFirstPageTextFollowsTheNumberOfPlants() {
        assertEquals("Artık bir bahçen var" to "Bugüne kadar çalıştığın 12 kelimenin her biri bir bitki oldu.", WhatsNew.firstPage(12))
        assertEquals("Artık bir bahçen var" to "Bugüne kadar çalıştığın kelime ilk bitkin oldu.", WhatsNew.firstPage(1))
        assertEquals("Her kelime bir bitki" to "Çalıştığın kelimeler bahçende büyür. İlk tohumun için bir kelime çalışman yeter.", WhatsNew.firstPage(0))
    }
}
