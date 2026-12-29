package com.enesseval.kilitkelime.core.learning

import com.enesseval.kilitkelime.core.review.ShareTexts
import com.enesseval.kilitkelime.core.content.GermanImporter
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.model.CardLang
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings

/** The language being learned (docs/V1_5_PLAN.md §8), not just one more deck. */
enum class LearningLanguage(val raw: String, val title: String) {
    EN("en", "İngilizce"), DE("de", "Almanca"), BOTH("both", "İkisi de");

    val english: Boolean get() = this != DE
    val german: Boolean get() = this != EN

    companion object {
        fun fromRaw(raw: String?) = entries.firstOrNull { it.raw == raw } ?: EN
    }
}

object Learning {
    /** What the learner chose; without the German words in the build it is always English. */
    fun language(db: SqlDb): LearningLanguage {
        val stored = LearningLanguage.fromRaw(Settings.string(db, SettingKey.LEARNING_LANGUAGE))
        return if (stored == LearningLanguage.EN || !GermanImporter.available(db)) LearningLanguage.EN else stored
    }

    /** Keeps the share texts' word for the language in step; also read once as the database opens. */
    fun name(language: LearningLanguage) {
        ShareTexts.languageName = if (language == LearningLanguage.DE) "Almanca" else "İngilizce"
    }

    /** Changes only the setting: decks, lists and progress stay, so going back finds them as they were. */
    fun set(language: LearningLanguage, db: SqlDb) {
        name(language)
        Settings.set(db, SettingKey.LEARNING_LANGUAGE, language.raw)
    }

    /** The language of the games and puzzles: with both, the one picked last. */
    fun gameLanguage(db: SqlDb): String = when (language(db)) {
        LearningLanguage.EN -> CardLang.EN
        LearningLanguage.DE -> CardLang.DE
        LearningLanguage.BOTH -> if (Settings.string(db, SettingKey.GAME_LANGUAGE) == CardLang.DE) CardLang.DE else CardLang.EN
    }

    fun setGameLanguage(lang: String, db: SqlDb) = Settings.set(db, SettingKey.GAME_LANGUAGE, lang)

    /** [decks] as the words are drawn for [language]. */
    fun decks(decks: List<DeckID>, language: LearningLanguage): List<DeckID> = when (language) {
        LearningLanguage.EN -> decks - DeckID.ALMANCA
        LearningLanguage.DE -> listOf(DeckID.ALMANCA)
        LearningLanguage.BOTH -> decks - DeckID.ALMANCA + DeckID.ALMANCA
    }

    /**
     * On `card c`: the words of the language being learned, both of them with [LearningLanguage.BOTH]. In the
     * places that show what was studied before (mistakes, watering, garden, counters). A German word looked
     * at from the German page while learning English stays out of the English screens.
     */
    const val LANGUAGE_C =
        "(EXISTS (SELECT 1 FROM settings WHERE key = 'learningLanguage' AND value = 'both') OR c.lang = CASE WHEN" +
            " EXISTS (SELECT 1 FROM settings WHERE key = 'learningLanguage' AND value = 'de')" +
            " AND EXISTS (SELECT 1 FROM card WHERE lang = 'de') THEN 'de' ELSE 'en' END)"
}
