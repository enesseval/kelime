package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.content.LanguageImporter
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.queries.WordFilter
import com.enesseval.kilitkelime.core.queries.WordQueries
import com.enesseval.kilitkelime.core.queries.WordSegment
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class EmptyAndSamplesTest {
    @After fun english() {
        com.enesseval.kilitkelime.core.review.ShareTexts.language = Languages.english
    }

    @Test fun aNewGermanOnlyLearnerIsToldWhereStudiedWordsWillBe() {
        val db = TestSupport.database()
        LanguageImporter.importIfNeeded(
            Languages.german,
            """{"contentVersion":1,"cards":[{"id":"de-x","word":"wort","pos":"v","level":"A1","tr":["anlam"],"example_en":"Aa wort.","example_tr":"Cümle."}]}""",
            db,
        )
        Learning.set(setOf("de"), db)
        assertTrue(WordQueries.list(WordSegment.ALL, db).isEmpty())
        assertEquals("Çalıştığın kelimeler burada görünecek.", WordSegment.ALL.emptyMessage("", WordFilter()))
        val nothing = "Aramana ya da filtrelerine uyan kelime yok."
        assertEquals(nothing, WordSegment.ALL.emptyMessage("xyz", WordFilter()))
        assertEquals(nothing, WordSegment.ALL.emptyMessage("", WordFilter(levels = setOf(CEFRLevel.B2))))
        assertEquals(WordSegment.FAVORITES.emptyText, WordSegment.FAVORITES.emptyMessage("", WordFilter()))
        assertEquals(nothing, WordSegment.FAVORITES.emptyMessage("xyz", WordFilter()))
    }

    /** Without its own samples a language's Pro preview would silently show English words. */
    @Test fun everyRegisteredLanguageHasItsOwnPreviewWords() {
        for (language in Languages.extra) {
            assertTrue("${language.name}: sample words are missing", language.samples.size >= 3)
            for ((article, word, meaning) in language.samples) {
                assertTrue("${language.name}: a sample without a word or meaning", word.isNotBlank() && meaning.isNotBlank())
                assertTrue("${language.name}: unknown article $article", article.isEmpty() || article in language.articles)
            }
        }
    }
}
