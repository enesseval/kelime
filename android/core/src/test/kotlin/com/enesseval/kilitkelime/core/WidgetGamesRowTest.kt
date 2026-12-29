package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.content.ContentImporter
import com.enesseval.kilitkelime.core.content.LanguageImporter
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.core.learning.SeededGenerator
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.DeckTag
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.model.PartOfSpeech
import com.enesseval.kilitkelime.core.model.Preferences
import com.enesseval.kilitkelime.core.review.ShareTexts
import com.enesseval.kilitkelime.core.dates.AppClock
import com.enesseval.kilitkelime.core.model.WidgetMode
import com.enesseval.kilitkelime.core.widgets.WidgetTimelineBuilder
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Test
import java.time.Instant
import java.time.ZoneId

/** SYNC 1.5, 13: the large widget offers games instead of the crossword to those without one. */
class WidgetGamesRowTest {
    @After fun restore() {
        ShareTexts.language = Languages.english
    }

    private fun file(code: String) = """{"contentVersion":1,"cards":[""" + (0 until 8).joinToString(",") { i ->
        val word = "$code${('a' + i)}ko"
        """{"id":"$code-$i","word":"$word","pos":"v","level":"A1","tr":["anlam $i"],"example_en":"Aa $word bb.","example_tr":"Cümle."}"""
    } + "]}"

    private fun db() = TestSupport.database().also { db ->
        val english = listOf("apple", "river", "cloud").map { TestSupport.card(it, CEFRLevel.A1, PartOfSpeech.NOUN, listOf("${it}anlam")) }
        ContentImporter.importIfNeeded(TestSupport.cardsJSON(1, english.map { it to listOf(DeckTag.GENERAL) }), db)
        for (language in Languages.extra) LanguageImporter.importIfNeeded(language, file(language.code), db)
        Preferences(level = CEFRLevel.A1, enabledDecks = listOf(DeckID.A1)).save(db)
    }

    private fun hasPuzzle(vararg codes: String): Boolean {
        val db = db()
        Learning.set(codes.toSet(), db)
        val clock = AppClock.fixed(Instant.parse("2027-01-04T09:00:00Z"), ZoneId.of("Europe/Istanbul"))
        return WidgetTimelineBuilder.current(db, clock, SeededGenerator(5u), WidgetMode.CARD).hasPuzzle
    }

    @Test fun onlyRussianAndArabicGetTheGamesRow() {
        for (codes in listOf(arrayOf("ru"), arrayOf("ar"), arrayOf("ru", "ar"))) assertEquals(codes.toList().toString(), false, hasPuzzle(*codes))
        for (codes in listOf(arrayOf("en"), arrayOf("es"), arrayOf("ru", "fr"))) assertEquals(codes.toList().toString(), true, hasPuzzle(*codes))
    }
}
