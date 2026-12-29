package com.enesseval.kilitkelime.core.learning

import com.enesseval.kilitkelime.core.content.LanguageImporter
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.db.query
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.model.LearningState
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings

/** A language beside English: the free hundred, its page's list and its switch (docs/V1_5_PLAN.md §3, §4, §9). */
object Extra {
    /**
     * On `card c`: everything except the other languages' words past their free ones without Pro; a word seen
     * before (it has a `card_state` row) stays open. Every place that puts words in front of the learner
     * (widget, quizzes, mistakes, watering) takes it.
     */
    const val UNLOCKED_C =
        "(c.lang = 'en' OR c.position <= CAST(COALESCE((SELECT value FROM settings WHERE key = 'freeCount_' || c.lang), '100') AS INTEGER)" +
            " OR EXISTS (SELECT 1 FROM settings WHERE key = 'is_pro' AND value = '1')" +
            " OR EXISTS (SELECT 1 FROM card_state seen WHERE seen.card_id = c.id))"

    /** [UNLOCKED_C] and of the languages being learned. */
    const val VISIBLE_C = "($UNLOCKED_C AND ${Learning.LANGUAGE_C})"

    data class Item(val card: Card, val state: LearningState, val locked: Boolean)

    /** The page's heading per topic, in file order; the words inside keep the file's order too. */
    data class Page(val code: String, val count: Int, val topics: List<Pair<String, List<Item>>>, val enabled: Boolean)

    fun freeCount(db: SqlDb, code: String): Int =
        Settings.string(db, "freeCount_$code")?.toIntOrNull() ?: LanguageImporter.FREE_COUNT

    fun items(db: SqlDb, code: String): List<Item> = db.query(
        """SELECT c.*, COALESCE(s.state, 'new') AS user_state, NOT $UNLOCKED_C AS locked
           FROM card c LEFT JOIN card_state s ON s.card_id = c.id WHERE c.lang = ? ORDER BY c.position""",
        listOf(code),
    ) { Item(Card.from(it), LearningState.fromRaw(it.string("user_state")) ?: LearningState.NEW, it.bool("locked")) }

    fun page(db: SqlDb, code: String): Page {
        val items = items(db, code)
        return Page(code, items.size, items.groupBy { it.card.topic.orEmpty() }.toList(), Learning.isOpen(db, code))
    }

    fun isLocked(cardID: String, db: SqlDb): Boolean =
        db.int("SELECT COUNT(*) FROM card c WHERE c.id = ? AND NOT $UNLOCKED_C", listOf(cardID)) > 0

    /** The words still behind Pro, once every free one has been seen; null when the card is not for this learner. */
    fun limitCard(db: SqlDb, code: String): Int? {
        if (Settings.bool(db, SettingKey.IS_PRO) || Settings.string(db, "limitDismissed_$code") == "1") return null
        val free = freeCount(db, code)
        // What Pro would still open: not the words already seen past the free ones.
        val rest = LanguageImporter.count(db, code) - free - db.int(
            "SELECT COUNT(*) FROM card c JOIN card_state s ON s.card_id = c.id WHERE c.lang = ? AND c.position > ?", listOf(code, free),
        )
        if (rest <= 0) return null
        val seen = db.int(
            """SELECT COUNT(*) FROM card c JOIN card_state s ON s.card_id = c.id
               WHERE c.lang = ? AND c.position <= ? AND (s.times_shown > 0 OR s.last_answered_on IS NOT NULL)""",
            listOf(code, free),
        )
        return if (seen >= free) rest else null
    }

    fun dismissLimitCard(db: SqlDb, code: String) = Settings.set(db, "limitDismissed_$code", "1")

    /** True the first time the limit card is seen (its signal goes once). */
    fun limitShownFirst(db: SqlDb, code: String): Boolean =
        (Settings.string(db, "limitShown_$code") != "1").also { Settings.set(db, "limitShown_$code", "1") }

    /** "İngilizce de kalsın mı?" is asked the first time a language is turned on beside English. */
    fun shouldAsk(db: SqlDb, code: String): Boolean = Settings.string(db, "asked_$code") != "1" && Learning.english(db)

    fun asked(db: SqlDb, code: String) = Settings.set(db, "asked_$code", "1")

    /** The page's switch. [only] is the answer "Yalnız …": it closes English and nothing else. */
    fun setEnabled(code: String, enabled: Boolean, db: SqlDb, only: Boolean = false) = db.transaction {
        if (enabled && only) Learning.set(Learning.codes(db) + code - Languages.EN, db)
        else if (enabled) Learning.setOpen(code, true, db)
        // Turning off the only open language goes back to English.
        else Learning.set(Learning.codes(db) - code, db)
        if (enabled) asked(db, code)
    }
}
