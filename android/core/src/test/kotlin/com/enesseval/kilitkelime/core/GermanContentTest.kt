package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.learning.Extra
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.content.LanguageImporter
import com.enesseval.kilitkelime.core.content.ContentImporter
import com.enesseval.kilitkelime.core.db.Migrations
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.db.strings
import com.enesseval.kilitkelime.core.learning.CardQueries
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.core.learning.Mistakes
import com.enesseval.kilitkelime.core.learning.SystemRandom
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.DeckTag
import com.enesseval.kilitkelime.core.model.PartOfSpeech
import com.enesseval.kilitkelime.core.model.Preferences
import com.enesseval.kilitkelime.core.model.ProEntitlement
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.queries.WordQueries
import com.enesseval.kilitkelime.core.queries.WordSegment
import com.enesseval.kilitkelime.core.queries.DeckQueries
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test
import java.io.File
import java.sql.DriverManager

/** The German deck (docs/V1_5_PLAN.md §1, §2, §7). The words here are made up for the tests. */
class GermanContentTest {
    /** The share texts' word for the language is shared by every test. */
    @org.junit.After fun englishAgain() { com.enesseval.kilitkelime.core.review.ShareTexts.language = com.enesseval.kilitkelime.core.model.Languages.english }

    private fun entry(id: String, word: String, pos: String, article: String? = null) =
        """{"id":"de-a1-$id","word":"$word","pos":"$pos","level":"A1","tr":["${id}anlam"],""" +
            (article?.let { """"article":"$it",""" } ?: "") + """"example_en":"Satz $word.","example_tr":"Cümle."}"""

    private val nouns = listOf("Tisch" to "der", "Lampe" to "die", "Buch" to "das", "Stuhl" to "der", "Tasse" to "die")
    private val verbs = listOf("gehen", "lesen", "sehen", "malen")

    private fun german(version: Int = 1, without: String? = null) = """{"contentVersion":$version,"freeCount":100,"cards":[""" +
        (nouns.map { entry(it.first.lowercase(), it.first, "n", it.second) } + verbs.map { entry(it, it, "v") } +
            entry("ich", "ich", "pron"))
            .filter { without == null || "\"de-a1-$without\"" !in it }
            .joinToString(",") + "]}"

    private val english = listOf("apple", "river", "cloud", "stone").map { TestSupport.card(it, CEFRLevel.A1, PartOfSpeech.NOUN, listOf("${it}anlam")) }

    private fun englishJSON(version: Int, cards: List<Card> = english) = TestSupport.cardsJSON(version, cards.map { it to listOf(DeckTag.GENERAL) })

    private fun db(vararg decks: DeckID, codes: Set<String> = setOf("en")) = TestSupport.database().also {
        ContentImporter.importIfNeeded(englishJSON(1), it)
        LanguageImporter.importIfNeeded(Languages.german, german(), it)
        Preferences(level = CEFRLevel.A1, enabledDecks = decks.toList()).save(it)
        Learning.set(codes, it)
    }

    @Test
    fun oldDatabaseKeepsItsProgress() {
        val db = JdbcSqlDb(DriverManager.getConnection("jdbc:sqlite::memory:"))
        for (version in 0 until 8) for (statement in Migrations.all[version]) db.execute(statement)
        db.execute("PRAGMA user_version = 8")
        db.execute("INSERT INTO card (id, word, pos, level, tr, example_en, example_tr) VALUES ('a1-apple','apple','n','A1','[\"elma\"]','','')")
        db.execute("INSERT INTO card_state (card_id, state, correct_streak, score) VALUES ('a1-apple','learned',3,8)")
        Migrations.migrate(db)
        assertEquals("en", db.strings("SELECT lang FROM card WHERE id = 'a1-apple'").single())
        assertEquals(8, db.int("SELECT score FROM card_state WHERE card_id = 'a1-apple'"))
    }

    @Test
    fun englishAndGermanImportsLeaveEachOtherAlone() {
        val db = db(DeckID.A1)
        assertEquals(10, LanguageImporter.count(db, "de"))
        // A newer English file without one of its cards.
        ContentImporter.importIfNeeded(englishJSON(2, english.drop(1)), db)
        assertEquals(10, LanguageImporter.count(db, "de"))
        assertEquals(3, db.int("SELECT COUNT(*) FROM card WHERE lang = 'en'"))
        // A newer German file without one of its cards; progress stays.
        db.execute("INSERT INTO card_state (card_id, state) VALUES ('de-a1-gehen','learned')")
        LanguageImporter.importIfNeeded(Languages.german, german(2, without = "gehen"), db)
        assertEquals(9, LanguageImporter.count(db, "de"))
        assertEquals(3, db.int("SELECT COUNT(*) FROM card WHERE lang = 'en'"))
        assertEquals(1, db.int("SELECT COUNT(*) FROM card_state WHERE card_id = 'de-a1-gehen'"))
    }

    @Test
    fun withoutTheFileThereIsNoGerman() {
        val db = db(DeckID.A1, codes = setOf("en", "de"))
        LanguageImporter.importIfNeeded(Languages.german, null, db)
        assertFalse(LanguageImporter.available(db, "de"))
        assertEquals(setOf("en"), Learning.codes(db))
        assertEquals(4, db.int("SELECT COUNT(*) FROM card"))
        LanguageImporter.importIfNeeded(Languages.german, german(), db)
        assertTrue(LanguageImporter.available(db, "de"))
    }

    @Test
    fun englishOnlySourcesNeverTakeGerman() {
        for (codes in listOf(setOf("en"), setOf("de"), setOf("en", "de"))) {
            val db = db(DeckID.A1, codes = codes)
            // Levels of English decks must not hold German cards of the same level.
            val levelOnly = CardQueries.candidates(listOf(DeckID.A1), db, lang = "en").map { it.cardID }
            assertTrue(levelOnly.none { it.startsWith("de-") })
            val english = CardQueries.candidates(Preferences.load(db).entitledDecks, db, lang = "en")
            assertTrue(english.none { it.cardID.startsWith("de-") })
            assertEquals(if ("en" in codes) 4 else 0, english.size)
        }
    }

    @Test
    fun onlyGermanSelectedDrawsOnlyGerman() {
        val db = db(DeckID.A1, codes = setOf("de"))
        val ids = CardQueries.candidates(Preferences.load(db).entitledDecks, db).map { it.cardID }
        assertEquals(10, ids.size)
        assertTrue(ids.all { it.startsWith("de-") })
    }

    @Test
    fun choicesShareTheLanguageAndArticlesGiveNothingAway() {
        val db = db(codes = setOf("de"))
        val rng = SystemRandom()
        val nounShown = nouns.map { "${it.second} ${it.first}" }
        repeat(20) {
            val noun = CardQueries.quizOptions(CardQueries.card("de-a1-tisch", db)!!, 4, db, rng)
            assertTrue(noun.toString(), noun.size == 4 && "der Tisch" in noun && noun.all { it in nounShown })
            val verb = CardQueries.quizOptions(CardQueries.card("de-a1-gehen", db)!!, 4, db, rng)
            assertTrue(verb.toString(), verb.size == 4 && verb.all { it in verbs })
            val pronoun = CardQueries.quizOptions(CardQueries.card("de-a1-ich", db)!!, 4, db, rng)
            assertTrue(pronoun.toString(), pronoun.none { it in nounShown } && pronoun.none { it in english.map(Card::word) })
            val apple = CardQueries.quizOptions(CardQueries.card(english[0].id, db)!!, 4, db, rng)
            assertTrue(apple.toString(), apple.all { it in english.map(Card::word) })
        }
        assertFalse(CardQueries.card("de-a1-tisch", db)!!.isSingleWord)
    }

    /** A hundred free words, the rest behind Pro (plan §3); here the free ones are three. */
    @Test
    fun wordsPastTheFreeOnesWaitForPro() {
        val db = db(codes = setOf("de"))
        Settings.set(db, "freeCount_de", "3")
        fun drawn() = CardQueries.candidates(emptyList(), db, lang = "de").map { it.cardID }.toSet()
        assertEquals(setOf("de-a1-tisch", "de-a1-lampe", "de-a1-buch"), drawn())
        assertEquals(listOf(false, false, false, true), Extra.items(db, "de").take(4).map { it.locked })
        assertEquals(null, Extra.limitCard(db, "de"))
        for (id in drawn()) db.execute("INSERT INTO card_state (card_id, state, times_shown) VALUES (?, 'struggling', 1)", listOf(id))
        assertEquals(7, Extra.limitCard(db, "de"))
        Extra.dismissLimitCard(db, "de")
        assertEquals(null, Extra.limitCard(db, "de"))
        // Pro (bought or the trial): everything; when it ends the rest leaves again and progress stays.
        ProEntitlement.cache(true, db)
        assertEquals(10, drawn().size)
        db.execute("INSERT INTO card_state (card_id, state) VALUES ('de-a1-stuhl', 'struggling')")
        assertTrue(Mistakes.all(db).any { it.cardID == "de-a1-stuhl" })
        // A word seen before stays open (plan §10); one never seen waits for Pro again.
        ProEntitlement.cache(false, db)
        assertEquals(4, drawn().size)
        assertTrue(Mistakes.all(db).any { it.cardID == "de-a1-stuhl" })
        assertFalse(Extra.isLocked("de-a1-stuhl", db))
        assertTrue(Extra.isLocked("de-a1-tasse", db))
        assertEquals(1, db.int("SELECT COUNT(*) FROM card_state WHERE card_id = 'de-a1-stuhl'"))
    }

    @Test
    fun theSwitchKeepsOrDropsEnglish() {
        val db = db(DeckID.A1)
        assertTrue(Extra.shouldAsk(db, "de"))
        Extra.setEnabled("de", true, db)
        assertEquals(setOf("en", "de"), Learning.codes(db))
        assertFalse(Extra.shouldAsk(db, "de"))
        Extra.setEnabled("de", true, db, only = true)
        assertEquals(setOf("de"), Learning.codes(db))
        Extra.setEnabled("de", false, db)
        assertEquals(setOf("en"), Learning.codes(db))
        // The English decks were never touched.
        assertEquals(listOf(DeckID.A1), Preferences.load(db).enabledDecks)
    }

    @Test
    fun germanIsFoundWithoutUmlauts() {
        val db = TestSupport.database()
        LanguageImporter.importIfNeeded(Languages.german, """{"contentVersion":1,"cards":[${entry("x", "Prüfstraße", "n", "die")}]}""", db)
        Learning.set(setOf("de"), db)
        for (needle in listOf("prüfstraße", "prufstrasse", "pruefstrasse", "die pruf")) {
            assertEquals(needle, 1, WordQueries.list(WordSegment.ALL, db, needle).size)
        }
    }

    /** The real list, where it exists (it is not in the repo): it must read. Only counts are checked. */
    @Test
    fun theRealFileReadsWhenPresent() {
        val file = File(TestSupport.repoRoot, "Content/almanca.json")
        assumeTrue(file.exists())
        val db = TestSupport.database()
        LanguageImporter.importIfNeeded(Languages.german, file.readText(), db)
        assertEquals(LanguageImporter.decode(file.readText()).cards.size, LanguageImporter.count(db, "de"))
    }
}
