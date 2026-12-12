package com.enesseval.kilitkelime.core.model

import com.enesseval.kilitkelime.core.db.SqlDb

/**
 * The "Yenilikler" pages shown once to a learner who updates to 1.4.0 (docs/V1_4_PLAN.md §10). A new install never
 * sees them: finishing the intro counts as seen.
 */
object WhatsNew {
    const val VERSION = "1.4.0"

    /** Done with the intro in an earlier version, and these pages not seen yet. */
    fun due(db: SqlDb): Boolean =
        Settings.bool(db, SettingKey.ONBOARDING_DONE) && Settings.string(db, SettingKey.WHATS_NEW_SEEN) != VERSION

    /** The trial's end page goes first; these pages then wait for the next launch. */
    fun shouldOpen(db: SqlDb, trialSummaryDue: Boolean): Boolean = due(db) && !trialSummaryDue

    fun markSeen(db: SqlDb) = Settings.set(db, SettingKey.WHATS_NEW_SEEN, VERSION)

    /** First page's title and body for a garden of [plants] plants. */
    fun firstPage(plants: Int): Pair<String, String> = when {
        plants <= 0 -> "Her kelime bir bitki" to "Çalıştığın kelimeler bahçende büyür. İlk tohumun için bir kelime çalışman yeter."
        plants == 1 -> "Artık bir bahçen var" to "Bugüne kadar çalıştığın kelime ilk bitkin oldu."
        else -> "Artık bir bahçen var" to "Bugüne kadar çalıştığın $plants kelimenin her biri bir bitki oldu."
    }
}
