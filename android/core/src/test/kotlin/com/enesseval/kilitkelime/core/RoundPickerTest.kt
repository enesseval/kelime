package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.dates.AppClock
import com.enesseval.kilitkelime.core.learning.LearningEvent
import com.enesseval.kilitkelime.core.learning.LearningStore
import com.enesseval.kilitkelime.core.learning.RoundPicker
import com.enesseval.kilitkelime.core.learning.SeededGenerator
import com.enesseval.kilitkelime.core.model.CardState
import com.enesseval.kilitkelime.core.model.LearningState
import com.enesseval.kilitkelime.core.model.ReviewSource
import com.enesseval.kilitkelime.core.review.QuickReview
import java.time.Instant
import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** The word score and the round pick, docs/V1_4_3_PLAN.md §10.3. */
class RoundPickerTest {
    private val db = TestSupport.bundled()
    private val ids = db.query("SELECT id FROM card ORDER BY id LIMIT 60") { it.requireString("id") }
    private val start = Instant.parse("2026-12-01T09:00:00Z")
    private fun clock(day: Int, minute: Int = 0) = AppClock.fixed(start.plusSeconds(day * 86_400L + minute * 60L), ZoneId.of("Europe/Istanbul"))
    private fun answer(card: String, correct: Boolean, day: Int, minute: Int = 0) =
        LearningStore.record(LearningEvent.Answered(correct), card, ReviewSource.QUICK_REVIEW, clock(day, minute), db)
    private fun score(card: String) = LearningStore.state(card, db).score

    @Test fun scoreRules() {
        val a = ids[0]
        assertEquals(1, score(a))
        answer(a, true, 0)
        assertEquals(2, score(a))
        answer(a, true, 0, 1)
        // At most +2 on one day.
        assertEquals(3, score(a))
        answer(a, true, 0, 2)
        assertEquals(3, score(a))
        answer(a, true, 1)
        assertEquals(4, score(a))
        // 4 and up: minus 3; 0–3: 0.
        answer(a, false, 2)
        assertEquals(1, score(a))
        answer(a, false, 3)
        assertEquals(0, score(a))
        LearningStore.record(LearningEvent.MarkedKnown, a, ReviewSource.WORD_DETAIL, clock(4), db)
        assertEquals(7, score(a))
        LearningStore.record(LearningEvent.HintUsed, a, ReviewSource.PUZZLE, clock(4), db)
        assertEquals(4, score(a))
        LearningStore.record(LearningEvent.MarkedStruggling, a, ReviewSource.WORD_DETAIL, clock(4), db)
        assertEquals(0, score(a))
        // The top is 10.
        for (day in 10 until 30) answer(ids[1], true, day)
        assertEquals(10, score(ids[1]))
    }

    @Test fun existingWordsStartFromTheirState() {
        val db = JdbcSqlDb(java.sql.DriverManager.getConnection("jdbc:sqlite::memory:"))
        com.enesseval.kilitkelime.core.db.Migrations.migrate(db, 0)
        for (column in listOf("score", "score_day", "score_gain")) db.execute("ALTER TABLE card_state DROP COLUMN $column")
        // v9 runs again below, so its columns go too.
        for (column in listOf("lang", "article", "plural", "plural_only", "topic", "position", "reading")) db.execute("ALTER TABLE card DROP COLUMN $column")
        db.execute("PRAGMA user_version = 7")
        db.execute("INSERT INTO card_state (card_id, state, correct_streak) VALUES ('n', 'new', 0), ('s', 'struggling', 1), ('l', 'learned', 2), ('l9', 'learned', 9)")
        com.enesseval.kilitkelime.core.db.Migrations.migrate(db)
        val scores = db.query("SELECT card_id AS id, score FROM card_state ORDER BY card_id") { it.requireString("id") to it.int("score") }.toMap()
        assertEquals(mapOf("l" to 7, "l9" to 10, "n" to 1, "s" to 1), scores)
    }

    private fun entry(i: Int, score: Int, seen: Long = 0) = RoundPicker.Entry("w$i", score, seen)

    @Test fun sevenLowThreeHigh() {
        val pool = (0 until 20).map { entry(it, if (it < 10) it % 3 else 5 + it % 4, it.toLong()) }
        val round = RoundPicker.pick(pool, 10, emptySet(), SeededGenerator(1u))
        assertEquals(10, round.size)
        val high = round.count { id -> pool.first { it.id == id }.score >= 4 }
        assertEquals(3, high)
        // The 7 low ones are the lowest of their group.
        val lows = round.filter { id -> pool.first { it.id == id }.score < 4 }.map { id -> pool.first { it.id == id }.score }
        assertTrue(lows.all { it <= 1 })
        // Other round sizes keep about 30 %.
        assertEquals(3, RoundPicker.pick(pool, 12, emptySet(), SeededGenerator(1u)).count { id -> pool.first { it.id == id }.score >= 4 }.coerceAtMost(3))
    }

    @Test fun equalScoresTakeTheLongestUnseen() {
        val pool = (0 until 20).map { entry(it, 1, (100 - it).toLong()) }
        val round = RoundPicker.pick(pool, 10, emptySet(), SeededGenerator(2u))
        assertEquals((10 until 20).map { "w$it" }.toSet(), round.toSet())
    }

    @Test fun lastTwoRoundsAreLeftOutUnlessThePoolIsSmall() {
        val pool = (0 until 30).map { entry(it, it % 3) }
        val avoid = (0 until 20).map { "w$it" }.toSet()
        assertTrue(RoundPicker.pick(pool, 10, avoid, SeededGenerator(3u)).none { it in avoid })
        // Only 12 words outside: the round is still 10 (here all outside), and a 15-word round relaxes.
        val small = pool.take(14)
        val relaxed = RoundPicker.pick(small, 10, small.take(8).map { it.id }.toSet(), SeededGenerator(3u))
        assertEquals(10, relaxed.size)
        assertTrue(relaxed.containsAll(small.drop(8).map { it.id }))
    }

    @Test fun onlyLowOrOnlyHighFillsTheRound() {
        assertEquals(10, RoundPicker.pick((0 until 15).map { entry(it, 2) }, 10, emptySet(), SeededGenerator(4u)).size)
        assertEquals(10, RoundPicker.pick((0 until 15).map { entry(it, 8) }, 10, emptySet(), SeededGenerator(4u)).size)
    }

    @Test fun threeQuickReviewRoundsNeverRepeat() {
        val rng = SeededGenerator(5u)
        val seen = mutableListOf<Set<String>>()
        repeat(3) {
            val round = QuickReview.start(db, rng, null, clock(0).today).map { it.id }
            assertEquals(10, round.size)
            assertEquals(10, round.toSet().size)
            for (earlier in seen) assertTrue(round.none { it in earlier })
            seen += round.toSet()
            for (id in round) answer(id, true, 0)
        }
    }
}
