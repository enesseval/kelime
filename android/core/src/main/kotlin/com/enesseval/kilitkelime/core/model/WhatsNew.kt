package com.enesseval.kilitkelime.core.model

import com.enesseval.kilitkelime.core.content.LanguageImporter
import com.enesseval.kilitkelime.core.db.SqlDb
import java.time.LocalDate

/**
 * The "Yenilikler" pages shown once to a learner who updates to 1.4.0 (docs/V1_4_PLAN.md §10). A new install never
 * sees them: finishing the intro counts as seen.
 */
object WhatsNew {
    const val VERSION = "1.4.0"

    /** The new languages' page (docs/V1_5_PLAN.md §4, §9): one page for those who update to 1.5, written from the registry. */
    const val LANGUAGES_VERSION = "1.5.0"
    private val languagesLast: LocalDate = LocalDate.of(2027, 2, 28)
    const val LANGUAGES_LATER = "Sonra"

    data class LanguagesPage(val title: String, val text: String, val button: String)

    /** For [languages], the ones beside English that this build has; never empty. */
    fun languagesPage(languages: List<Language>): LanguagesPage {
        val one = languages.singleOrNull()
        return if (one != null) {
            LanguagesPage(
                "${one.name} geldi",
                "Kilit ekranında artık ${one.name} kelimeler de görebilirsin. İlk 100 kelime ücretsiz.",
                "${one.toName} bak",
            )
        } else {
            LanguagesPage(
                "Yeni diller geldi",
                languages.joinToString(", ") { it.name } + "\nHer birinde ilk 100 kelime ücretsiz.",
                "Dil seç",
            )
        }
    }

    fun languagesDue(db: SqlDb, today: LocalDate): Boolean =
        Settings.bool(db, SettingKey.ONBOARDING_DONE) && today <= languagesLast &&
            Languages.extra.any { LanguageImporter.available(db, it.code) } &&
            Settings.string(db, SettingKey.WHATS_NEW_GERMAN_SEEN) != LANGUAGES_VERSION

    /** Done with the intro in an earlier version, and these pages not seen yet. */
    fun due(db: SqlDb): Boolean =
        Settings.bool(db, SettingKey.ONBOARDING_DONE) && Settings.string(db, SettingKey.WHATS_NEW_SEEN) != VERSION

    /** The trial's end page goes first; these pages then wait for the next launch. */
    fun shouldOpen(db: SqlDb, trialSummaryDue: Boolean): Boolean = due(db) && !trialSummaryDue

    /** Marks both pages: a new install sees neither, and whoever saw the languages one is not shown the older one. */
    fun markSeen(db: SqlDb) {
        Settings.set(db, SettingKey.WHATS_NEW_SEEN, VERSION)
        Settings.set(db, SettingKey.WHATS_NEW_GERMAN_SEEN, LANGUAGES_VERSION)
    }

    /** First page's title and body for a garden of [plants] plants. */
    fun firstPage(plants: Int): Pair<String, String> = when {
        plants <= 0 -> "Her kelime bir bitki" to "Çalıştığın kelimeler bahçende büyür. İlk tohumun için bir kelime çalışman yeter."
        plants == 1 -> "Artık bir bahçen var" to "Bugüne kadar çalıştığın kelime ilk bitkin oldu."
        else -> "Artık bir bahçen var" to "Bugüne kadar çalıştığın $plants kelimenin her biri bir bitki oldu."
    }
}
