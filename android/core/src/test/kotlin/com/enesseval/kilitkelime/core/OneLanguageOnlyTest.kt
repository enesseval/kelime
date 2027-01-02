package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.content.ContentImporter
import com.enesseval.kilitkelime.core.content.LanguageImporter
import com.enesseval.kilitkelime.core.dates.AppClock
import com.enesseval.kilitkelime.core.games.ExamQuiz
import com.enesseval.kilitkelime.core.games.GameWords
import com.enesseval.kilitkelime.core.garden.Garden
import com.enesseval.kilitkelime.core.learning.CardQueries
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.core.learning.Mistakes
import com.enesseval.kilitkelime.core.learning.SeededGenerator
import com.enesseval.kilitkelime.core.learning.WidgetQueue
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.DeckTag
import com.enesseval.kilitkelime.core.model.Goal
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.model.PartOfSpeech
import com.enesseval.kilitkelime.core.model.Preferences
import com.enesseval.kilitkelime.core.queries.StatsQueries
import com.enesseval.kilitkelime.core.queries.WordQueries
import com.enesseval.kilitkelime.core.queries.WordSegment
import com.enesseval.kilitkelime.core.review.QuickReview
import com.enesseval.kilitkelime.core.widgets.WidgetTimelineBuilder
import java.time.LocalDate
import java.time.ZoneId
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/V1_5_PLAN.md §12: with one language open, not one word of the others anywhere (made-up words). */
class OneLanguageOnlyTest {
    private val zone = ZoneId.of("Europe/Istanbul")
    private val today = LocalDate.of(2027, 1, 4)
    private val clock = AppClock.fixed(today.atTime(12, 0).atZone(zone).toInstant(), zone)

    @After fun restore() {
        com.enesseval.kilitkelime.core.review.ShareTexts.language = Languages.english
    }

    private fun file(code: String) = """{"contentVersion":1,"cards":[""" + (0 until 8).joinToString(",") { i ->
        val word = "$code${('a' + i)}ko"
        """{"id":"$code-$i","word":"$word","pos":"v","level":"A1","tr":["$code anlam $i"],"example_en":"Aa $word bb cc dd.","example_tr":"Cümle."}"""
    } + "]}"

    /** Every language the app has, each card struggling, starred and answered: the most tempting to show. */
    private fun database(): JdbcSqlDb {
        val db = TestSupport.database()
        val english = listOf("apple", "river", "cloud", "stone", "bread", "chair", "table", "house")
            .map { TestSupport.card(it, CEFRLevel.A1, PartOfSpeech.NOUN, listOf("${it}anlam")) }
        ContentImporter.importIfNeeded(TestSupport.cardsJSON(1, english.map { it to listOf(DeckTag.GENERAL, DeckTag.YDS) }), db)
        for (language in Languages.extra) LanguageImporter.importIfNeeded(language, file(language.code), db)
        Preferences(level = CEFRLevel.A1, enabledDecks = listOf(DeckID.A1, DeckID.YDS)).save(db)
        db.execute(
            "INSERT INTO card_state (card_id, state, favorite, times_shown, score, last_answered_on) SELECT id, 'struggling', 1, 1, -5, ? FROM card",
            listOf(today.minusDays(1).toString()),
        )
        Goal.save(DeckID.YDS, null, db)
        return db
    }

    @Test fun noScreenShowsAWordOfAClosedLanguage() {
        val codes = Languages.all.map { it.code }
        assertEquals(listOf("en", "de", "es", "fr", "ru", "ar"), codes)
        for (only in codes) {
            val db = database()
            // The widget queue is filled with every language first, then all but one are closed.
            Learning.set(codes.toSet(), db)
            WidgetTimelineBuilder.build(db, clock, SeededGenerator(9uL))
            Learning.set(setOf(only), db)
            WidgetQueue.clearCurrentAndFuture(db, clock)
            fun check(pool: String, langs: Collection<String>) = assertTrue("$only $pool: ${langs.toSet()}", langs.all { it == only })

            val snapshots = WidgetTimelineBuilder.build(db, clock, SeededGenerator(1uL))
            check("widget", snapshots.mapNotNull { it.card?.lang })
            check("previous word", snapshots.mapNotNull { it.previousCard?.lang })
            check("struggling widget", snapshots.flatMap { s -> s.struggling.map { it.lang } })
            check("ring", WidgetTimelineBuilder.ringSnapshots(db, clock).mapNotNull { it.card?.lang })
            check("decks", CardQueries.cards(CardQueries.candidates(Preferences.load(db).entitledDecks, db).map { it.cardID }, db).map { it.lang })
            check("mistakes", CardQueries.cards(Mistakes.all(db).map { it.cardID }, db).map { it.lang })
            check("garden", CardQueries.cards(Garden.plants(db, today).map { it.cardID }, db).map { it.lang })
            check("quick review", QuickReview.start(db, SeededGenerator(2uL), null, today).map { it.card.lang })
            check("watering", QuickReview.startWatering(db, SeededGenerator(3uL), today).map { it.card.lang })
            for (segment in WordSegment.entries) {
                check("list $segment", WordQueries.list(segment, db).map { it.card.lang })
                check("search $segment", WordQueries.list(segment, db, "a").map { it.card.lang })
            }
            check("games", GameWords.pick(db, SeededGenerator(4uL), 10).map { it.lang })
            check("weekly word", listOfNotNull(StatsQueries.weekly(db, clock, today.minusDays(1), false).wordOfWeek?.lang))
            // The exam card and its quiz are English.
            assertEquals(only == "en", Goal.today(db, clock) != null)
            if (only != "en") assertTrue(ExamQuiz.questions(db, SeededGenerator(5uL), DeckID.YDS).isEmpty())
            // An old link to a word of a closed language opens nothing.
            for (code in codes) assertEquals("$only link $code", code == only, Learning.shows(if (code == "en") "a1-apple" else "$code-0", db))
            assertEquals(codes - only, Learning.closed(db).map { it.code })
        }
    }

    /** A queue filled before the language was turned off, refilled without being cleared: the word on screen goes too. */
    @Test fun aQueuedWordOfAClosedLanguageLeavesTheScreen() {
        val db = database()
        Learning.set(setOf("en"), db)
        assertTrue(WidgetQueue.refill(db, clock, SeededGenerator(6uL)).isNotEmpty())
        Learning.set(setOf("de"), db)
        val after = WidgetQueue.refill(db, clock, SeededGenerator(7uL))
        assertTrue(after.isNotEmpty())
        assertTrue(after.all { CardQueries.card(it.cardID, db)?.lang == "de" })
        assertEquals("de", CardQueries.card(WidgetQueue.current(db, clock)!!.cardID, db)?.lang)
    }

    @Test fun thePreviousWordIsNeverOfALanguageTurnedOff() {
        val db = database()
        Learning.set(setOf("de"), db)
        WidgetTimelineBuilder.build(db, clock, SeededGenerator(9uL))
        // A day later the learner changes language: the queue drops what is on screen and ahead, the past stays.
        val later = AppClock.fixed(clock.now.plusSeconds(86_400), zone)
        WidgetQueue.markShown(db, later.now)
        Learning.set(setOf("es"), db)
        WidgetQueue.clearCurrentAndFuture(db, later)
        val snapshots = WidgetTimelineBuilder.build(db, later, SeededGenerator(8uL))
        assertTrue(snapshots.all { it.card?.lang == "es" })
        assertFalse(snapshots.any { it.previousCard?.lang == "de" })
        assertNull(WidgetQueue.previous(snapshots.first().slotStart, db)?.takeIf { it.cardID.startsWith("de-") })
    }
}
