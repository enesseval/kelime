package com.enesseval.kilitkelime.core.learning

import com.enesseval.kilitkelime.core.content.GermanImporter
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.db.query
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.LearningState
import com.enesseval.kilitkelime.core.model.Preferences
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings

/** The free hundred, the page's list and its switch (docs/V1_5_PLAN.md §3, §4). */
object German {
    /**
     * On `card c`: everything except German words past the free ones without Pro. Every place that puts
     * words in front of the learner (widget, quizzes, mistakes, watering) takes it.
     */
    const val UNLOCKED_C =
        "(c.lang <> 'de' OR c.position <= CAST(COALESCE((SELECT value FROM settings WHERE key = 'germanFreeCount'), '100') AS INTEGER)" +
            " OR EXISTS (SELECT 1 FROM settings WHERE key = 'is_pro' AND value = '1'))"

    data class Item(val card: Card, val state: LearningState, val locked: Boolean)

    /** The page's heading per topic, in file order; the words inside keep the file's order too. */
    data class Page(val count: Int, val topics: List<Pair<String, List<Item>>>, val enabled: Boolean)

    fun freeCount(db: SqlDb): Int =
        if (Settings.string(db, SettingKey.GERMAN_FREE_COUNT) == null) GermanImporter.FREE_COUNT
        else Settings.int(db, SettingKey.GERMAN_FREE_COUNT) ?: GermanImporter.FREE_COUNT

    fun items(db: SqlDb): List<Item> = db.query(
        """SELECT c.*, COALESCE(s.state, 'new') AS user_state, NOT $UNLOCKED_C AS locked
           FROM card c LEFT JOIN card_state s ON s.card_id = c.id WHERE c.lang = 'de' ORDER BY c.position""",
    ) { Item(Card.from(it), LearningState.fromRaw(it.string("user_state")) ?: LearningState.NEW, it.bool("locked")) }

    fun page(db: SqlDb): Page {
        val items = items(db)
        return Page(items.size, items.groupBy { it.card.topic.orEmpty() }.toList(), DeckID.ALMANCA in Preferences.load(db).enabledDecks)
    }

    fun isLocked(cardID: String, db: SqlDb): Boolean =
        db.int("SELECT COUNT(*) FROM card c WHERE c.id = ? AND NOT $UNLOCKED_C", listOf(cardID)) > 0

    /** The words still behind Pro, once every free one has been seen; null when the card is not for this learner. */
    fun limitCard(db: SqlDb): Int? {
        if (Settings.bool(db, SettingKey.IS_PRO) || Settings.bool(db, SettingKey.GERMAN_LIMIT_DISMISSED)) return null
        val free = freeCount(db)
        val rest = GermanImporter.count(db) - free
        if (rest <= 0) return null
        val seen = db.int(
            """SELECT COUNT(*) FROM card c JOIN card_state s ON s.card_id = c.id
               WHERE c.lang = 'de' AND c.position <= ? AND (s.times_shown > 0 OR s.last_answered_on IS NOT NULL)""",
            listOf(free),
        )
        return if (seen >= free) rest else null
    }

    fun dismissLimitCard(db: SqlDb) = Settings.setBool(db, SettingKey.GERMAN_LIMIT_DISMISSED, true)

    /** "İngilizce de kalsın mı?" is asked the first time the switch is turned on with an English source on. */
    fun shouldAsk(db: SqlDb): Boolean =
        !Settings.bool(db, SettingKey.GERMAN_ASKED) &&
            (Preferences.load(db).enabledDecks.any { it != DeckID.ALMANCA } || UserLists.hasEnabledLists(db))

    /**
     * The page's switch. [onlyGerman] is the answer "Yalnız Almanca": the English decks and the own lists
     * (English words) go off; they are turned on again where they always were.
     */
    fun setEnabled(enabled: Boolean, db: SqlDb, onlyGerman: Boolean = false) = db.transaction {
        val prefs = Preferences.load(db)
        val others = prefs.enabledDecks - DeckID.ALMANCA
        val decks = when {
            !enabled -> others
            onlyGerman -> listOf(DeckID.ALMANCA)
            else -> others + DeckID.ALMANCA
        }
        prefs.copy(enabledDecks = decks).save(db)
        if (enabled) Settings.setBool(db, SettingKey.GERMAN_ASKED, true)
        if (enabled && onlyGerman) db.execute("UPDATE user_list SET enabled = 0")
    }
}
