package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.crossword.LanguagePuzzle
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.content.LanguageImporter
import com.enesseval.kilitkelime.core.queries.WordSegment
import com.enesseval.kilitkelime.core.queries.WordQueries
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Goal
import com.enesseval.kilitkelime.core.garden.Garden
import com.enesseval.kilitkelime.core.content.ContentImporter
import com.enesseval.kilitkelime.core.crossword.DailyPuzzleSummary
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.games.GameWords
import com.enesseval.kilitkelime.core.games.WordHunt
import com.enesseval.kilitkelime.core.learning.CardQueries
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.core.learning.Mistakes
import com.enesseval.kilitkelime.core.learning.SeededGenerator
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.DeckTag
import com.enesseval.kilitkelime.core.model.PartOfSpeech
import com.enesseval.kilitkelime.core.model.Preferences
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test
import java.io.File
import java.time.LocalDate

/** docs/V1_5_PLAN.md §8. The words here are made up, except where the real file is read and nothing is printed. */
class LearningLanguageTest {
    /** The share texts' word for the language is shared by every test. */
    @org.junit.After fun englishAgain() { com.enesseval.kilitkelime.core.review.ShareTexts.language = com.enesseval.kilitkelime.core.model.Languages.english }

    private fun german(words: List<String>) = """{"contentVersion":1,"cards":[""" + words.mapIndexed { i, w ->
        """{"id":"de-a1-$i","word":"$w","pos":"v","level":"A1","tr":["anlam$i"],"example_en":"Wir $w heute gern.","example_tr":"Cümle."}"""
    }.joinToString(",") + "]}"

    private val english = listOf("apple", "river", "cloud", "stone", "bread", "chair")
        .map { TestSupport.card(it, CEFRLevel.A1, PartOfSpeech.NOUN, listOf("${it}anlam")) }

    private fun db(germanText: String? = german(listOf("abc", "bcd", "cde", "def", "efg", "fgh"))) = TestSupport.database().also { db ->
        ContentImporter.importIfNeeded(TestSupport.cardsJSON(1, english.map { it to listOf(DeckTag.GENERAL) }), db)
        LanguageImporter.importIfNeeded(Languages.german, germanText, db)
        Preferences(level = CEFRLevel.A1, enabledDecks = listOf(DeckID.A1)).save(db)
    }

    /** The large widget's "7/7" belongs to the language it was solved in. */
    @Test fun theWidgetsPuzzleSummaryIsKeptPerLanguage() {
        val db = db()
        val day = LocalDate.of(2027, 1, 1)
        DailyPuzzleSummary(day, 7, 7).save(db, lang = "de")
        assertNull(DailyPuzzleSummary.load(db))
        Learning.set(setOf("de"), db)
        assertEquals(7, DailyPuzzleSummary.load(db)?.solved)
        DailyPuzzleSummary(day, 1, 8).save(db)
        assertEquals(7, DailyPuzzleSummary.load(db)?.solved)
        Learning.set(setOf("en"), db)
        assertEquals(1, DailyPuzzleSummary.load(db)?.solved)
    }

    private fun drawn(db: JdbcSqlDb) = CardQueries.candidates(Preferences.load(db).entitledDecks, db).map { it.cardID }

    @Test fun theLanguageDecidesWhatIsDrawnAndGoingBackChangesNothing() {
        val db = db()
        db.execute("INSERT INTO card_state (card_id, state) VALUES (?, 'struggling')", listOf(english[0].id))
        val before = drawn(db)
        assertEquals(6, before.size)

        Learning.set(setOf("de"), db)
        assertEquals(6, drawn(db).size)
        assertTrue(drawn(db).all { it.startsWith("de-") })
        assertTrue(Mistakes.all(db).all { it.cardID.startsWith("de-") })
        assertTrue(GameWords.pick(db, SeededGenerator(1uL), 10).all { it.isForeign })

        Learning.set(setOf("en", "de"), db)
        assertEquals(12, drawn(db).size)
        assertTrue(GameWords.pick(db, SeededGenerator(1uL), 10).none { it.isForeign })
        Learning.setGameLanguage("de", db)
        assertTrue(GameWords.pick(db, SeededGenerator(1uL), 10).all { it.isForeign })

        Learning.set(setOf("en"), db)
        assertEquals(before, drawn(db))
        assertEquals(listOf(DeckID.A1), Preferences.load(db).enabledDecks)
        assertEquals(1, db.int("SELECT COUNT(*) FROM card_state WHERE state = 'struggling'"))
    }

    @Test fun withoutTheFileItIsAlwaysEnglish() {
        val db = db(null)
        Learning.set(setOf("de"), db)
        assertEquals(setOf("en"), Learning.codes(db))
        assertEquals(6, drawn(db).size)
    }

    @Test fun noEnglishWordOnAnyListOfAGermanOnlyLearner() {
        val db = db()
        for (card in english.take(3)) db.execute("INSERT INTO card_state (card_id, state, favorite) VALUES (?, 'struggling', 1)", listOf(card.id))
        db.execute("UPDATE card_state SET state = 'learned' WHERE card_id = ?", listOf(english[2].id))
        val today = LocalDate.of(2027, 1, 4)
        assertEquals(3, Garden.plants(db, today).size)
        Settings.setBool(db, SettingKey.ONBOARDING_DONE, true)
        Goal.save(DeckID.YDS, today.plusDays(30), db)

        Learning.set(setOf("de"), db)
        assertTrue(Garden.plants(db, today).isEmpty())
        for (segment in WordSegment.entries) assertTrue(segment.name, WordQueries.list(segment, db, "anlam").all { it.card.isForeign })
        assertNull(Goal.current(db, today))

        Learning.set(setOf("en", "de"), db)
        assertEquals(3, Garden.plants(db, today).size)
        assertNotNull(Goal.current(db, today))
    }

    @Test fun germanWordsStayOutOfTheEnglishScreens() {
        val db = db()
        val word = db.query("SELECT id FROM card WHERE lang = 'de' LIMIT 1") { it.requireString("id") }.single()
        db.execute("INSERT INTO card_state (card_id, state, favorite) VALUES (?, 'struggling', 1)", listOf(word))
        val today = LocalDate.of(2027, 1, 4)
        assertTrue(Garden.plants(db, today).isEmpty())
        assertTrue(WordQueries.list(WordSegment.STRUGGLING, db).isEmpty())
        assertTrue(WordQueries.list(WordSegment.ALL, db).none { it.card.isForeign })
        // A closed language is in no search and not among the starred words; both come back with it.
        assertTrue(WordQueries.list(WordSegment.ALL, db, "anlam").none { it.card.isForeign })
        assertTrue(WordQueries.list(WordSegment.FAVORITES, db).isEmpty())

        Learning.set(setOf("en", "de"), db)
        assertEquals(listOf(word), WordQueries.list(WordSegment.FAVORITES, db).map { it.card.id })
        assertEquals(1, Garden.plants(db, today).size)
    }

    @Test fun germanLettersStayInTheWordSearch() {
        val db = db(german(listOf("müde", "süß", "öffnen", "ärgern", "heißen", "grün", "fünf")))
        Learning.set(setOf("de"), db)
        val hunt = WordHunt.next(db, SeededGenerator(3uL))!!
        assertTrue(hunt.words.all { it.answer.length == it.card.word.length })
        assertTrue(hunt.words.any { word -> word.answer.any { it in "ÄÖÜß" } })
    }

    @Test fun tooFewWordsMakeNoPuzzle() {
        val db = db()
        Learning.set(setOf("de"), db)
        assertNull(LanguagePuzzle.daily("de", LocalDate.of(2027, 1, 1), db))
    }

    @Test fun thirtyDaysOfPuzzlesFromTheFreeWords() {
        val file = File(TestSupport.repoRoot, "Content/almanca.json")
        assumeTrue(file.exists())
        val db = db(file.readText())
        Learning.set(setOf("de"), db)
        val first = LocalDate.of(2027, 1, 1)
        for (offset in 0L until 30) {
            val puzzle = LanguagePuzzle.daily("de", first.plusDays(offset), db)
            assertNotNull("day $offset", puzzle)
            val cards = CardQueries.cards(puzzle!!.entries.map { it.cardID }, db)
            assertTrue(cards.all(LanguagePuzzle::usable))
            assertEquals(0, db.int("SELECT COUNT(*) FROM card WHERE position > 100 AND id IN (${cards.joinToString { "'${it.id}'" }})"))
        }
    }
}
