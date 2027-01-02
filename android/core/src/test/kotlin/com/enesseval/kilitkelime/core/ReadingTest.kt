package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.content.ContentImporter
import com.enesseval.kilitkelime.core.content.LanguageImporter
import com.enesseval.kilitkelime.core.model.DeckTag
import com.enesseval.kilitkelime.core.model.ReadingLabel
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.garden.Garden
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.core.model.Language
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.learning.CardQueries
import com.enesseval.kilitkelime.core.queries.WordQueries
import com.enesseval.kilitkelime.core.queries.WordSegment
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

/** docs/V1_5_PLAN.md §9: the reading field and an article that ends in an apostrophe (made-up words). */
class ReadingTest {
    private val fransizsi = Language(
        "fx", "Fransızsı", "Fransızsıyla", "Fransızsıya", "Fransızsısı",
        contentFile = "fx.json", deckTag = "fransizsi", speech = "fr-FR", articles = listOf("le", "la", "l'"), latin = false,
    )
    private val before = Languages.extra

    @Before fun register() {
        Languages.extra = before + fransizsi
    }

    @After fun unregister() {
        Languages.extra = before
        com.enesseval.kilitkelime.core.review.ShareTexts.language = Languages.english
    }

    private fun database(): SqlDb {
        val db = TestSupport.database()
        val cards = listOf(
            Triple("fx-1", "l'", "eau") to "spasibo",
            Triple("fx-2", "la", "rue") to null,
            Triple("fx-3", "l’", "ami") to null,
        ).joinToString(",") { (word, reading) ->
            val (id, article, text) = word
            val extra = reading?.let { ""","reading":"$it"""" }.orEmpty()
            """{"id":"$id","word":"$text","article":"$article","pos":"n","level":"A1","tr":["anlam $id"],"example_en":"Aa $article $text.","example_tr":"Cümle."$extra}"""
        }
        LanguageImporter.importIfNeeded(fransizsi, """{"contentVersion":1,"cards":[$cards]}""", db)
        Learning.set(setOf("fx"), db)
        return db
    }

    @Test fun anApostropheArticleJoinsTheWord() {
        val db = database()
        val cards = CardQueries.cards(listOf("fx-1", "fx-2", "fx-3"), db).associateBy { it.id }
        assertEquals("l'eau", cards.getValue("fx-1").display)
        assertEquals("la rue", cards.getValue("fx-2").display)
        assertEquals("l’ami", cards.getValue("fx-3").display)
        assertEquals("l'e" to "__", cards.getValue("fx-1").selfTestPattern)
        db.execute("INSERT INTO card_state (card_id, state, times_shown) VALUES ('fx-1', 'struggling', 1)")
        assertEquals("l'eau", Garden.plants(db, java.time.LocalDate.of(2027, 1, 1)).single().word)
    }

    @Test fun theReadingIsKeptAndSearchFindsIt() {
        val db = database()
        val cards = CardQueries.cards(listOf("fx-1", "fx-2"), db).associateBy { it.id }
        assertEquals("spasibo", cards.getValue("fx-1").reading)
        assertNull(cards.getValue("fx-2").reading)
        assertEquals(listOf("fx-1"), WordQueries.list(WordSegment.ALL, db, "Spasi").map { it.card.id })
        assertTrue(WordQueries.list(WordSegment.ALL, db, "l'eau").any { it.card.id == "fx-1" })
    }

    /** In a language written with Latin letters the reading is shown but not searched: "tin" does not find "think". */
    @Test fun aLatinLanguageIsNotSearchedByReading() {
        val db = database()
        Languages.extra = before + fransizsi.copy(latin = true)
        assertEquals(emptyList<String>(), WordQueries.list(WordSegment.ALL, db, "Spasi").map { it.card.id })

        val english = TestSupport.database()
        ContentImporter.importIfNeeded(
            TestSupport.cardsJSON(1, listOf(TestSupport.card("think").copy(reading = "tink") to listOf(DeckTag.GENERAL))), english,
        )
        val card = CardQueries.cards(listOf("b1-think"), english).single()
        assertEquals("tink", card.reading)
        english.execute("INSERT INTO card_state (card_id, state, favorite) VALUES ('b1-think', 'learned', 1)")
        assertEquals(1, WordQueries.list(WordSegment.LEARNED, english, "thin").size)
        assertEquals(0, WordQueries.list(WordSegment.LEARNED, english, "tink").size)
    }

    @Test fun theReadingIsWrittenOutAsInThePlan() {
        assertEquals("Okunuşu: privet", ReadingLabel.PREFIX + "privet")
        assertEquals("[privet]", ReadingLabel.short("privet"))
        assertEquals("Okunuşu, privet", ReadingLabel.spoken("privet"))
        assertEquals(listOf("ru", "ar"), listOf(Languages.russian, Languages.arabic, Languages.german, Languages.spanish, Languages.french, Languages.english).filter { !it.latin }.map { it.code })
    }
}
