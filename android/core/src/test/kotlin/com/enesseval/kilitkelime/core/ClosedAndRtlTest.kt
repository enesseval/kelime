package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.content.LanguageImporter
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.games.SentenceTokens
import com.enesseval.kilitkelime.core.learning.CardQueries
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.core.model.Language
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.queries.WordQueries
import com.enesseval.kilitkelime.core.queries.WordSegment
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

/** docs/V1_5_PLAN.md §9, "Kapalı dilin kelimeleri" and the right-to-left rules (made-up words). */
class ClosedAndRtlTest {
    private fun language(code: String, rtl: Boolean) =
        Language(code, code, code, code, code, contentFile = "$code.json", deckTag = code, speech = "ar", rtl = rtl)

    private val before = Languages.extra

    @Before fun register() {
        Languages.extra = before + language("ux", false) + language("uy", true)
    }

    @After fun unregister() {
        Languages.extra = before
        com.enesseval.kilitkelime.core.review.ShareTexts.language = Languages.english
    }

    private fun import(db: SqlDb, code: String, word: String, sentence: String) = LanguageImporter.importIfNeeded(
        Languages.of(code)!!,
        """{"contentVersion":1,"cards":[{"id":"$code-1","word":"$word","pos":"n","level":"A1","tr":["anlam $code"],"example_en":"$sentence","example_tr":"Cümle."}]}""",
        db,
    )

    private fun database() = TestSupport.database().also {
        import(it, "ux", "vorka", "Aa vorka bb cc.")
        import(it, "uy", "مَدْرَسَة", "هَذِه مَدْرَسَة كَبِيرَة جِدّا")
        for (id in listOf("ux-1", "uy-1")) it.execute("INSERT INTO card_state (card_id, state, favorite) VALUES (?, 'learned', 1)", listOf(id))
    }

    private fun found(db: SqlDb, segment: WordSegment, search: String = "") =
        WordQueries.list(segment, db, search).map { it.card.id }.filter { it.startsWith("u") }.sorted()

    @Test fun onlyOpenLanguagesAreListedSearchedAndKept() {
        val db = database()
        Learning.set(setOf("ux"), db)
        for (segment in listOf(WordSegment.ALL, WordSegment.LEARNED, WordSegment.FAVORITES)) {
            assertEquals(segment.name, listOf("ux-1"), found(db, segment))
        }
        assertEquals(listOf("ux-1"), found(db, WordSegment.ALL, "anlam"))
        assertEquals(emptyList<String>(), found(db, WordSegment.FAVORITES, "مدرسة"))
        Learning.set(setOf("ux", "uy"), db)
        for (segment in listOf(WordSegment.ALL, WordSegment.LEARNED, WordSegment.FAVORITES)) {
            assertEquals(segment.name, listOf("ux-1", "uy-1"), found(db, segment))
        }
    }

    @Test fun aSearchWithoutHarakatFindsTheWordAndTheWordKeepsThem() {
        val db = database()
        Learning.set(setOf("uy"), db)
        assertEquals(listOf("uy-1"), found(db, WordSegment.ALL, "مدرسة"))
        assertEquals(listOf("uy-1"), found(db, WordSegment.ALL, "مدرسه"))
        assertEquals("مَدْرَسَة", CardQueries.cards(listOf("uy-1"), db).single().word)
        for (written in listOf("أ", "إ", "آ", "ٱ")) assertEquals(written, "ا", WordQueries.normalize(written))
        assertEquals("ي", WordQueries.normalize("ى"))
        assertEquals("ه", WordQueries.normalize("ة"))
    }

    /** The order of the words is the written one; only the screen lays them out from the right. */
    @Test fun aRightToLeftSentenceKeepsItsWordOrder() {
        val db = database()
        val card = CardQueries.cards(listOf("uy-1"), db).single()
        val tokens = SentenceTokens.tokens(card)!!
        assertEquals(card.exampleEN, SentenceTokens.sentence(tokens))
        assertTrue(Languages.of(card.lang)!!.rtl)
    }
}
