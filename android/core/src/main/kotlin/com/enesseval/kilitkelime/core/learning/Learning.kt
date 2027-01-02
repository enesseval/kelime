package com.enesseval.kilitkelime.core.learning

import com.enesseval.kilitkelime.core.content.LanguageImporter
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.model.Language
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.review.ShareTexts

/** The languages being learned, at least one (docs/V1_5_PLAN.md §9). Stored as "en,de". */
object Learning {
    /** The stored codes; "both" is what the first 1.5 builds wrote. */
    fun parse(raw: String?): Set<String> =
        raw.orEmpty().split(",").filter { it.isNotEmpty() }.flatMap { if (it == "both") listOf(Languages.EN, "de") else listOf(it) }.toSet()

    /** What the learner chose among what this build has; English when that is nothing. In the registry's order. */
    fun open(db: SqlDb): List<Language> {
        val chosen = parse(Settings.string(db, SettingKey.LEARNING_LANGUAGE))
        return Languages.all.filter { it.code in chosen && (it.code == Languages.EN || LanguageImporter.available(db, it.code)) }
            .ifEmpty { listOf(Languages.english) }
    }

    fun codes(db: SqlDb): Set<String> = open(db).map { it.code }.toSet()
    fun isOpen(db: SqlDb, code: String): Boolean = code in codes(db)
    fun english(db: SqlDb): Boolean = isOpen(db, Languages.EN)

    /** False for someone learning only languages without crosswords (SYNC 1.5, 13). */
    fun hasPuzzle(db: SqlDb): Boolean = open(db).any { it.puzzles }

    /** The open languages beside English. */
    fun extras(db: SqlDb): List<Language> = open(db).filter { it.code != Languages.EN }

    /** The languages this build has words for: English, and every other one whose file is bundled. */
    fun available(db: SqlDb): List<Language> =
        Languages.all.filter { it.code == Languages.EN || LanguageImporter.available(db, it.code) }

    /** The languages this build has that are off, English among them. */
    fun closed(db: SqlDb): List<Language> = codes(db).let { open -> available(db).filter { it.code !in open } }

    /** Whether the card is of a language being learned; an old link to another one opens nothing. */
    fun shows(cardID: String, db: SqlDb): Boolean =
        db.int("SELECT COUNT(*) FROM card c WHERE c.id = ? AND $LANGUAGE_C", listOf(cardID)) > 0

    /** The language the share texts and campaigns name: English while it is open, otherwise the first one. */
    private fun named(codes: Set<String>): Language =
        if (codes.isEmpty() || Languages.EN in codes) Languages.english else Languages.all.firstOrNull { it.code in codes } ?: Languages.english

    /** Keeps the share texts' language in step; also read once as the database opens. */
    fun announce(db: SqlDb) {
        ShareTexts.language = named(codes(db))
    }

    /** Changes only the setting: decks, lists and progress stay, so going back finds them as they were. */
    fun set(codes: Set<String>, db: SqlDb) {
        val kept = codes.ifEmpty { setOf(Languages.EN) }
        Settings.set(db, SettingKey.LEARNING_LANGUAGE, Languages.all.map { it.code }.filter { it in kept }.joinToString(","))
        ShareTexts.language = named(kept)
    }

    /** Turns one language on or off. The last open one stays. */
    fun setOpen(code: String, on: Boolean, db: SqlDb) {
        val now = codes(db)
        val next = if (on) now + code else now - code
        if (next.isNotEmpty()) set(next, db)
    }

    /** The language of the games and puzzles: the one picked last among the open ones. */
    fun gameLanguage(db: SqlDb): String {
        val open = open(db).map { it.code }
        return Settings.string(db, SettingKey.GAME_LANGUAGE)?.takeIf { it in open } ?: open.first()
    }

    fun setGameLanguage(lang: String, db: SqlDb) = Settings.set(db, SettingKey.GAME_LANGUAGE, lang)

    /** `,en,de,` as SQL; no setting reads as English. */
    private const val CHOSEN =
        "(',' || REPLACE(COALESCE((SELECT value FROM settings WHERE key = 'learningLanguage'), 'en'), 'both', 'en,de') || ',')"

    /**
     * On `card c`: the words of the languages being learned. In the places that show what was studied before
     * (mistakes, watering, garden, counters). A word looked at from its language's page while that language
     * is off stays out of the other screens. English when none of the chosen ones has words in this build.
     */
    const val LANGUAGE_C =
        "(instr($CHOSEN, ',' || c.lang || ',') > 0 OR (c.lang = 'en' AND NOT EXISTS" +
            " (SELECT 1 FROM card k WHERE k.lang <> 'en' AND instr($CHOSEN, ',' || k.lang || ',') > 0)))"
}
