package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.content.ContentImporter
import com.enesseval.kilitkelime.core.content.LanguageImporter
import com.enesseval.kilitkelime.core.crossword.LanguagePuzzle
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.games.GameWords
import com.enesseval.kilitkelime.core.games.WordHunt
import com.enesseval.kilitkelime.core.garden.Garden
import com.enesseval.kilitkelime.core.learning.CardQueries
import com.enesseval.kilitkelime.core.learning.Extra
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.core.learning.Mistakes
import com.enesseval.kilitkelime.core.learning.SeededGenerator
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.DeckTag
import com.enesseval.kilitkelime.core.model.Language
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.model.PartOfSpeech
import com.enesseval.kilitkelime.core.model.Preferences
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.model.WhatsNew
import com.enesseval.kilitkelime.core.queries.WordQueries
import com.enesseval.kilitkelime.core.queries.WordSegment
import com.enesseval.kilitkelime.core.review.QuickReview
import com.enesseval.kilitkelime.core.review.ShareTexts
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate

/** docs/V1_5_PLAN.md §9: three made-up languages beside English. No rule may depend on their number or names. */
class ManyLanguagesTest {
    private fun made(code: String, name: String) = Language(
        code, name, "${name}yla", "${name}ya", "${name}sı", contentFile = "$code.json", deckTag = "deck-$code", speech = "en-US",
    )

    private val qa = made("qa", "Birdili")
    private val qb = made("qb", "İkidili")
    private val qc = made("qc", "Üçdili")
    private val before = Languages.extra

    init {
        Languages.extra = listOf(qa, qb, qc)
    }

    @After fun restore() {
        Languages.extra = before
        ShareTexts.language = Languages.english
    }

    private val today = LocalDate.of(2027, 1, 4)

    private fun file(code: String, count: Int = 8) = """{"contentVersion":1,"cards":[""" + (0 until count).joinToString(",") { i ->
        val word = "$code${('a' + i)}ko"
        """{"id":"$code-$i","word":"$word","pos":"v","level":"A1","tr":["$code anlam $i"],"example_en":"Aa $word bb cc dd.","example_tr":"Cümle."}"""
    } + "]}"

    private val english = listOf("apple", "river", "cloud", "stone", "bread", "chair")
        .map { TestSupport.card(it, CEFRLevel.A1, PartOfSpeech.NOUN, listOf("${it}anlam")) }

    /** [files] are the languages that have one. */
    private fun db(vararg files: Language = arrayOf(qa, qb, qc)) = TestSupport.database().also { db ->
        ContentImporter.importIfNeeded(TestSupport.cardsJSON(1, english.map { it to listOf(DeckTag.GENERAL) }), db)
        for (language in Languages.extra) LanguageImporter.importIfNeeded(language, file(language.code).takeIf { language in files }, db)
        Preferences(level = CEFRLevel.A1, enabledDecks = listOf(DeckID.A1)).save(db)
    }

    private fun drawn(db: JdbcSqlDb) = CardQueries.candidates(Preferences.load(db).entitledDecks, db).map { it.cardID }

    /** Every card studied, wrong and starred, so a closed language's words would be the most tempting. */
    private fun tempt(db: JdbcSqlDb) {
        db.execute("INSERT INTO card_state (card_id, state, favorite, times_shown, score, last_answered_on) SELECT id, 'struggling', 1, 1, -5, ? FROM card", listOf(today.minusDays(1).toString()))
    }

    @Test fun noPoolHoldsAWordOfAClosedLanguage() {
        val db = db()
        tempt(db)
        val codes = listOf("en", "qa", "qb", "qc")
        // Every non-empty set of the four.
        for (mask in 1 until 16) {
            val open = codes.filterIndexed { i, _ -> mask and (1 shl i) != 0 }.toSet()
            Learning.set(open, db)
            fun check(pool: String, langs: Collection<String>) = assertTrue("$open $pool: ${langs.toSet()}", langs.all { it in open })
            val cards = CardQueries.cards(drawn(db), db)
            check("decks", cards.map { it.lang })
            assertEquals("$open", open, cards.map { it.lang }.toSet())
            check("mistakes", CardQueries.cards(Mistakes.all(db).map { it.cardID }, db).map { it.lang })
            check("garden", CardQueries.cards(Garden.plants(db, today).map { it.cardID }, db).map { it.lang })
            check("quick review", QuickReview.start(db, SeededGenerator(1uL), null, today).map { it.card.lang })
            check("watering", QuickReview.startWatering(db, SeededGenerator(2uL), today).map { it.card.lang })
            check("struggling list", WordQueries.list(WordSegment.STRUGGLING, db).map { it.card.lang })
            for (code in open) {
                Learning.setGameLanguage(code, db)
                val game = GameWords.pick(db, SeededGenerator(3uL), 10)
                assertTrue("$open game $code", game.isNotEmpty() && game.all { it.lang == code })
                for (card in game.take(3)) {
                    val options = CardQueries.quizOptions(card, 4, db, SeededGenerator(4uL))
                    val own = db.query("SELECT word FROM card WHERE lang = ?", listOf(code)) { it.requireString("word") }.toSet()
                    assertTrue("$open choices $options", options.all { option -> own.any { it.equals(option, ignoreCase = true) } })
                }
                WordHunt.next(db, SeededGenerator(5uL), today = today)?.let { hunt -> assertTrue(hunt.words.all { it.card.lang == code }) }
            }
        }
    }

    @Test fun theOldSettingValuesCarryOver() {
        Languages.extra = before
        val db = TestSupport.database()
        LanguageImporter.importIfNeeded(Languages.german, file("de"), db)
        assertEquals(setOf("en"), Learning.codes(db))
        for ((stored, open) in listOf("en" to setOf("en"), "de" to setOf("de"), "both" to setOf("en", "de"), "zz" to setOf("en"), "" to setOf("en"))) {
            Settings.set(db, SettingKey.LEARNING_LANGUAGE, stored)
            assertEquals(stored, open, Learning.codes(db))
            // The SQL reads the setting the same way.
            assertEquals(stored, "de" in open, db.int("SELECT COUNT(*) FROM card c WHERE ${Learning.LANGUAGE_C}") > 0)
        }
        Settings.set(db, SettingKey.LEARNING_LANGUAGE, "both")
        assertEquals(8, db.int("SELECT COUNT(*) FROM card c WHERE ${Learning.LANGUAGE_C}"))
    }

    @Test fun aLanguageWithoutItsFileIsNotThere() {
        val db = db(qa, qc)
        assertEquals(listOf("en", "qa", "qc"), Learning.available(db).map { it.code })
        Learning.set(setOf("qb"), db)
        assertEquals(setOf("en"), Learning.codes(db))
        assertEquals(6, drawn(db).size)
        Learning.set(setOf("qa", "qb"), db)
        assertEquals(setOf("qa"), Learning.codes(db))
        assertTrue(drawn(db).all { it.startsWith("qa-") })
    }

    @Test fun oneImportLeavesTheOthersAlone() {
        val db = db()
        LanguageImporter.importIfNeeded(qb, null, db)
        assertEquals(8, LanguageImporter.count(db, "qa"))
        assertEquals(0, LanguageImporter.count(db, "qb"))
        assertEquals(8, LanguageImporter.count(db, "qc"))
        assertEquals(6, db.int("SELECT COUNT(*) FROM card WHERE lang = 'en'"))
    }

    @Test fun closingALanguageAndOpeningItAgainKeepsProgress() {
        val db = db()
        Learning.set(setOf("en", "qa", "qb"), db)
        db.execute("INSERT INTO card_state (card_id, state, correct_streak) VALUES ('qb-1', 'learned', 3)")
        val before = drawn(db)
        Learning.setOpen("qb", false, db)
        assertTrue(drawn(db).none { it.startsWith("qb-") })
        Learning.setOpen("qb", true, db)
        assertEquals(before, drawn(db))
        assertEquals(3, db.int("SELECT correct_streak FROM card_state WHERE card_id = 'qb-1'"))
        // The last open language stays.
        Learning.set(setOf("qc"), db)
        Learning.setOpen("qc", false, db)
        assertEquals(setOf("qc"), Learning.codes(db))
    }

    @Test fun onlyClosesEnglishAndNoOtherLanguage() {
        val db = db()
        Learning.set(setOf("en", "qa"), db)
        Extra.setEnabled("qb", true, db, only = true)
        assertEquals(setOf("qa", "qb"), Learning.codes(db))
        assertEquals("Birdili", ShareTexts.languageName)
    }

    @Test fun eachLanguageHasItsOwnFreeWords() {
        val db = db()
        Learning.set(setOf("qa", "qb"), db)
        Settings.set(db, "freeCount_qa", "2")
        Settings.set(db, "freeCount_qb", "5")
        assertEquals(7, drawn(db).size)
        Settings.setBool(db, SettingKey.IS_PRO, true)
        assertEquals(16, drawn(db).size)
    }

    @Test fun aLanguageMarkedWithoutPuzzlesMakesNone() {
        Languages.extra = listOf(qa.copy(puzzles = false), qb, qc)
        val db = db()
        Learning.set(setOf("qa"), db)
        assertNull(LanguagePuzzle.daily("qa", today, db))
    }

    @Test fun thePageForTheNewLanguagesIsWrittenFromTheRegistry() {
        assertEquals("Birdili geldi", WhatsNew.languagesPage(listOf(qa)).title)
        assertEquals("Birdiliya bak", WhatsNew.languagesPage(listOf(qa)).button)
        val many = WhatsNew.languagesPage(listOf(qa, qb))
        assertEquals("Yeni diller geldi", many.title)
        assertEquals("Birdili, İkidili\nHer birinde ilk 100 kelime ücretsiz.", many.text)
        assertEquals("Dil seç", many.button)
    }
}
