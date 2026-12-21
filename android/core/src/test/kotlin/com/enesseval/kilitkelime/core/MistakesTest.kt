package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.dates.AppClock
import com.enesseval.kilitkelime.core.db.query
import com.enesseval.kilitkelime.core.learning.LearningEvent
import com.enesseval.kilitkelime.core.learning.LearningStore
import com.enesseval.kilitkelime.core.learning.Mistakes
import com.enesseval.kilitkelime.core.model.ReviewSource
import java.time.Instant
import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** "Yanlışlarım", docs/V1_4_3_PLAN.md §6.6. */
class MistakesTest {
    private val db = TestSupport.bundled()
    private val ids = db.query("SELECT id FROM card ORDER BY id LIMIT 20") { it.requireString("id") }
    private val start = Instant.parse("2026-12-01T09:00:00Z")

    private fun clock(day: Int, minute: Int = 0) =
        AppClock.fixed(start.plusSeconds(day * 86_400L + minute * 60L), ZoneId.of("Europe/Istanbul"))

    private fun answer(card: String, correct: Boolean, day: Int, minute: Int = 0, source: ReviewSource = ReviewSource.QUICK_REVIEW) {
        LearningStore.record(LearningEvent.Answered(correct), card, source, clock(day, minute), db)
    }

    private fun list() = Mistakes.byRule(db).map { it.cardID }

    @Test fun twoDaysTakeItOut() {
        answer(ids[0], false, 0)
        answer(ids[0], true, 0, 5)
        assertEquals(listOf(ids[0]), list())
        answer(ids[0], true, 1)
        assertTrue(list().isEmpty())
    }

    @Test fun wrongInBetweenStartsOver() {
        answer(ids[0], false, 0)
        answer(ids[0], true, 1)
        answer(ids[0], false, 2)
        answer(ids[0], true, 3)
        assertEquals(listOf(ids[0]), list())
        answer(ids[0], true, 4)
        assertTrue(list().isEmpty())
    }

    @Test fun puzzleHintPutsItIn() {
        Mistakes.hint(ids[1], clock(0), db)
        assertEquals(listOf(ids[1]), list())
        // A widget answer does not put a word in.
        answer(ids[2], false, 0, source = ReviewSource.WIDGET)
        assertEquals(listOf(ids[1]), list())
    }

    @Test fun freeRoundTakesTheOldestTen() {
        for (i in 0 until 18) answer(ids[i], false, 0, i)
        val all = Mistakes.all(db)
        assertEquals(ids.take(10).reversed(), Mistakes.round(all, false))
        assertEquals(ids.take(18).reversed().take(15), Mistakes.round(all, true))
        assertNull(Mistakes.takeCapNotice(18, true, db))
        assertEquals("18 zorlandığın kelime var, ilk 10'unu çalışıyorsun.", Mistakes.takeCapNotice(18, false, db))
        assertNull(Mistakes.takeCapNotice(18, false, db))
        assertEquals("7/10 doğru", Mistakes.summary(7, 10, 0))
        assertEquals("7/10 doğru · 2 kelime listeden çıktı", Mistakes.summary(7, 10, 2))
    }

    @Test fun updateTakesInThirtyDaysOnce() {
        answer(ids[0], false, 0)
        answer(ids[1], false, 20)
        Mistakes.ensureSince(db, clock(45).today)
        Mistakes.ensureSince(db, clock(90).today)
        assertEquals(listOf(ids[1]), list())
    }

    @Test fun struggling_words_join_the_list() {
        // A widget answer does not enter by the rule, but the word is struggling: one list.
        answer(ids[2], false, 0, source = ReviewSource.WIDGET)
        assertTrue(list().isEmpty())
        assertEquals(listOf(ids[2]), Mistakes.all(db).map { it.cardID })
    }

    @Test fun cardNeedsThree() {
        answer(ids[0], false, 0)
        answer(ids[1], false, 0)
        assertTrue(Mistakes.all(db).size < Mistakes.CARD_MIN)
        answer(ids[2], false, 0)
        assertEquals(Mistakes.CARD_MIN, Mistakes.all(db).size)
    }
}
