package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.content.LanguageImporter
import com.enesseval.kilitkelime.core.crossword.LanguagePuzzle
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.games.GameWords
import com.enesseval.kilitkelime.core.games.SentenceTokens
import com.enesseval.kilitkelime.core.games.WordHunt
import com.enesseval.kilitkelime.core.learning.CardQueries
import com.enesseval.kilitkelime.core.learning.Extra
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.core.learning.SeededGenerator
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.Language
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.model.PaywallText
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import com.enesseval.kilitkelime.core.review.QuickReview
import com.enesseval.kilitkelime.core.review.ReviewQuestion
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test
import java.io.File
import java.time.LocalDate

/**
 * The real word files, where they exist (they are not in the repo). Only counts and ids are checked or
 * reported: no word of theirs is written here or printed.
 */
class RealLanguageFilesTest {
    private val counts = mapOf("es" to 552, "fr" to 555, "ru" to 550, "ar" to 505)
    private val today = LocalDate.of(2027, 1, 4)

    @After fun english() {
        com.enesseval.kilitkelime.core.review.ShareTexts.language = Languages.english
    }

    private fun each(check: (Language, SqlDb) -> Unit) {
        val present = counts.keys.map { Languages.of(it)!! }.filter { File(TestSupport.repoRoot, "Content/${it.contentFile}").exists() }
        assumeTrue(present.isNotEmpty())
        for (language in present) {
            val db = TestSupport.database()
            LanguageImporter.importIfNeeded(language, File(TestSupport.repoRoot, "Content/${language.contentFile}").readText(), db)
            Learning.set(setOf(language.code), db)
            check(language, db)
        }
    }

    private fun cards(language: Language, db: SqlDb): List<Card> =
        CardQueries.cards(db.query("SELECT id FROM card WHERE lang = ?", listOf(language.code)) { it.requireString("id") }, db)

    @Test fun countsTopicsAndTheFreeHundred() = each { language, db ->
        val code = language.code
        assertEquals(code, counts.getValue(code), LanguageImporter.count(db, code))
        assertEquals(code, 23, db.int("SELECT COUNT(DISTINCT topic) FROM card WHERE lang = ?", listOf(code)))
        assertEquals(code, 100, Extra.items(db, code).count { !it.locked })
        assertEquals("$code articles", 0, cards(language, db).count { !it.article.isNullOrEmpty() && it.article !in language.articles })
    }

    @Test fun everyPoolIsFilledAndHoldsOnlyThatLanguage() = each { language, db ->
        val code = language.code
        val questions = QuickReview.start(db, SeededGenerator(1uL), null, today)
        assertEquals(code, 10, questions.size)
        assertTrue(code, questions.all { it.card.lang == code && (it.kind as ReviewQuestion.Kind.Meaning).options.size == 4 })
        val match = GameWords.pick(db, SeededGenerator(2uL), 24)
        assertTrue("$code match", match.size >= 15 && match.all { it.lang == code })
        val sentences = GameWords.pick(db, SeededGenerator(3uL), 10) { SentenceTokens.usable(it) }
        assertTrue("$code sentences ${sentences.size}", sentences.size >= 5 && sentences.all { it.lang == code })
        val hunt = WordHunt.next(db, SeededGenerator(4uL), today = today)
        val puzzle = LanguagePuzzle.daily(code, today, db)
        if (language.puzzles) {
            assertNotNull("$code word hunt", hunt)
            assertNotNull("$code puzzle", puzzle)
        } else {
            assertNull("$code word hunt", hunt)
            assertNull("$code puzzle", puzzle)
        }
    }

    @Test fun sentenceCardsKeepTheSentenceAndTheNames() = each { language, db ->
        val capitalInside = mutableListOf<String>()
        for (card in cards(language, db)) {
            val parts = card.exampleEN.trim().split(Regex("\\s+"))
            // A capital inside a sentence is a name: the registry must list it, so it keeps it at a start too.
            parts.forEachIndexed { i, part ->
                val bare = part.trim { !it.isLetter() }
                if (i > 0 && bare.firstOrNull()?.isUpperCase() == true && parts[i - 1].last() !in ".!?—:" && bare !in language.names) {
                    capitalInside += card.id
                }
            }
            val tokens = SentenceTokens.tokens(card) ?: continue
            assertEquals(card.id, parts.joinToString(" "), SentenceTokens.sentence(tokens))
            assertTrue(card.id, tokens.all { token -> token.any { it.isLetterOrDigit() } })
        }
        assertEquals("${language.code} names", emptyList<String>(), capitalInside)
    }

    @Test fun aSingleLanguageSpeaksOfNoOther() = each { language, db ->
        val words = PaywallText.Words(listOf(language to LanguageImporter.count(db, language.code)), english = false)
        val texts = mutableListOf<String>()
        for (trigger in listOf(PaywallTrigger.BASE, PaywallTrigger.MOMENT, PaywallTrigger.LANGUAGE, PaywallTrigger.GARDEN)) {
            texts += PaywallText.headline(trigger, words)
            texts += PaywallText.subtitle(trigger, words).orEmpty()
            texts += PaywallText.bullets(trigger, words)
        }
        texts += QuickReview.start(db, SeededGenerator(5uL), null, today).map { it.kicker }
        for (other in Languages.all.filter { it.code != language.code }) {
            for (name in listOf(other.name, other.possessive.uppercase(java.util.Locale.forLanguageTag("tr-TR")))) {
                assertEquals("${language.code} names $name", 0, texts.count { name in it })
            }
        }
    }

    /** SYNC 2027-01-02, 5: an install with the words of before gets the readings on the same cards. */
    @Test fun readingsReachCardsAlreadyThereAndProgressStays() {
        val files = listOf("de", "es", "fr").map { Languages.of(it)!! }
            .associateWith { File(TestSupport.repoRoot, "Content/${it.contentFile}") }.filterValues { it.exists() }
        assumeTrue(files.isNotEmpty())
        for ((language, file) in files) {
            val code = language.code
            val now = Json.parseToJsonElement(file.readText()).jsonObject
            val before = JsonObject(
                now + ("contentVersion" to JsonPrimitive(1)) +
                    ("cards" to JsonArray(now.getValue("cards").jsonArray.map { JsonObject(it.jsonObject - "reading") })),
            )
            val db = TestSupport.database()
            LanguageImporter.importIfNeeded(language, before.toString(), db)
            val total = LanguageImporter.count(db, code)
            assertEquals(code, 0, db.int("SELECT COUNT(*) FROM card WHERE lang = ? AND reading IS NOT NULL", listOf(code)))
            db.execute("INSERT INTO card_state (card_id, state, favorite, correct_streak) SELECT id, 'learned', 1, 3 FROM card WHERE lang = ?", listOf(code))

            LanguageImporter.importIfNeeded(language, file.readText(), db)

            assertEquals(code, total, LanguageImporter.count(db, code))
            assertEquals(code, total, db.int("SELECT COUNT(*) FROM card WHERE lang = ? AND reading <> ''", listOf(code)))
            assertEquals(code, total, db.int("SELECT COUNT(*) FROM card_state WHERE state = 'learned' AND favorite = 1 AND correct_streak = 3"))
        }
    }

    @Test fun splittingHandlesMarksApostrophesAndNames() {
        fun card(lang: String, sentence: String) = Card(
            "t", "x", com.enesseval.kilitkelime.core.model.PartOfSpeech.NOUN, com.enesseval.kilitkelime.core.model.CEFRLevel.A1,
            listOf("x"), sentence, "Cümle.", lang = lang,
        )
        fun tokens(lang: String, sentence: String) = SentenceTokens.tokens(card(lang, sentence))!!
        assertEquals(listOf("¿quieres", "un", "té", "frío?"), tokens("es", "¿Quieres un té frío?"))
        assertEquals("¿Quieres", SentenceTokens.shown("¿quieres", 0))
        assertEquals(listOf("¡qué", "día", "tan", "raro!"), tokens("es", "¡Qué día tan raro!"))
        assertEquals("Paul", tokens("fr", "Paul aime son vélo rouge.").first())
        assertEquals(listOf("l'oiseau", "chante", "très", "tôt !"), tokens("fr", "L'oiseau chante très tôt !"))
        assertEquals(listOf("мой", "сосед —", "старый", "повар."), tokens("ru", "Мой сосед — старый повар."))
        assertEquals("Анна", tokens("ru", "Анна пьёт горячий чай.").first())
        assertEquals(listOf("هَلْ", "تُرِيدُ", "شَايًا،", "أَمْ", "لَا؟"), tokens("ar", "هَلْ تُرِيدُ شَايًا، أَمْ لَا؟"))
    }
}
