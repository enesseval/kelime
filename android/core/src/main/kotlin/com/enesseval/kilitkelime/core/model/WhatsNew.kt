package com.enesseval.kilitkelime.core.model

import com.enesseval.kilitkelime.core.db.SqlDb
import java.time.LocalDate

/**
 * The "Yenilikler" pages shown once to a learner who updates to 1.4.0 (docs/V1_4_PLAN.md §10). A new install never
 * sees them: finishing the intro counts as seen.
 */
object WhatsNew {
    const val VERSION = "1.4.0"

    /** "Kar yağdı" (docs/SYNC.md, "1.4.4 ekleri" §7): one winter page for those who update to 1.4.4. */
    const val WINTER_VERSION = "1.4.4"
    private val winterLast: LocalDate = LocalDate.of(2027, 2, 28)
    const val WINTER_TITLE = "Kar yağdı"
    const val WINTER_TEXT = "Kartların üstünde kar birikti. Parmağınla süpür, biraz bekle, yine yağar."
    const val WINTER_GO_ON = "Devam"
    const val WINTER_TURN_ON = "Kış temasını aç"
    const val WINTER_LATER = "Şimdi değil"
    const val WINTER_NOTE = "Açınca uygulama koyu görünür. Profil'den kapatabilirsin."
    const val WINTER_LOOK = "İncele ›"

    /** The campaign's line: with the old price when there is a discount to show. */
    fun winterPriceLine(price: String, was: String?): String =
        if (was != null) "Yılbaşı hediyesi: ömür boyu Pro $was yerine $price" else "Yılbaşına özel: ömür boyu Pro $price"

    fun winterDue(db: SqlDb, today: LocalDate): Boolean =
        Settings.bool(db, SettingKey.ONBOARDING_DONE) && WinterTheme.season(today) && today <= winterLast &&
            Settings.string(db, SettingKey.WHATS_NEW_WINTER_SEEN) != WINTER_VERSION

    /** Done with the intro in an earlier version, and these pages not seen yet. */
    fun due(db: SqlDb): Boolean =
        Settings.bool(db, SettingKey.ONBOARDING_DONE) && Settings.string(db, SettingKey.WHATS_NEW_SEEN) != VERSION

    /** The trial's end page goes first; these pages then wait for the next launch. */
    fun shouldOpen(db: SqlDb, trialSummaryDue: Boolean): Boolean = due(db) && !trialSummaryDue

    /** Marks both pages: a new install sees neither, and whoever saw the winter one is not shown the older one. */
    fun markSeen(db: SqlDb) {
        Settings.set(db, SettingKey.WHATS_NEW_SEEN, VERSION)
        Settings.set(db, SettingKey.WHATS_NEW_WINTER_SEEN, WINTER_VERSION)
    }

    /** First page's title and body for a garden of [plants] plants. */
    fun firstPage(plants: Int): Pair<String, String> = when {
        plants <= 0 -> "Her kelime bir bitki" to "Çalıştığın kelimeler bahçende büyür. İlk tohumun için bir kelime çalışman yeter."
        plants == 1 -> "Artık bir bahçen var" to "Bugüne kadar çalıştığın kelime ilk bitkin oldu."
        else -> "Artık bir bahçen var" to "Bugüne kadar çalıştığın $plants kelimenin her biri bir bitki oldu."
    }
}
