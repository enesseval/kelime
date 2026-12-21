package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.db.query
import com.enesseval.kilitkelime.core.games.ExamQuiz
import com.enesseval.kilitkelime.core.learning.SystemRandom
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.Goal
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.model.YDSPlan
import java.time.Instant
import java.time.LocalDate
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** YDS Hazırlık Planı, docs/V1_4_3_PLAN.md §8.7. */
class YDSPlanTest {
    private val db = TestSupport.bundled()
    private val march27 = Instant.parse("2027-03-27T12:00:00Z")
    private val march29 = Instant.parse("2027-03-29T12:00:00Z")
    private val today = LocalDate.parse("2026-12-21")

    private fun own() = Settings.setBool(db, SettingKey.YDS_PLAN_OWNED, true)

    @Test fun planEndsWithTheExam() {
        own()
        assertTrue(YDSPlan.active(db, march27))
        assertFalse(YDSPlan.active(db, march29))
    }

    @Test fun opensOnlyTheYdsExam() {
        own()
        assertTrue(YDSPlan.opensExam(db, march27, false, DeckID.YDS))
        assertFalse(YDSPlan.opensExam(db, march27, false, DeckID.IELTS))
    }

    @Test fun offeredOnlyToYdsWithoutProOrPlan() {
        assertTrue(YDSPlan.sellable(db, march27, false, DeckID.YDS))
        assertFalse(YDSPlan.sellable(db, march27, true, DeckID.YDS))
        assertFalse(YDSPlan.sellable(db, march27, false, DeckID.YOKDIL))
        assertFalse(YDSPlan.sellable(db, march29, false, DeckID.YDS))
        own()
        assertFalse(YDSPlan.sellable(db, march27, false, DeckID.YDS))
    }

    @Test fun miniExam() {
        val ids = db.query("SELECT c.id AS id FROM card c JOIN card_deck d ON d.card_id = c.id WHERE d.deck = 'yds' ORDER BY c.id LIMIT 30") {
            it.requireString("id")
        }
        for (id in ids) db.execute("INSERT OR REPLACE INTO card_state (card_id, state) VALUES (?, 'learned')", listOf(id))
        val questions = ExamQuiz.questions(db, SystemRandom(), DeckID.YDS)
        assertEquals(ExamQuiz.SIZE, questions.size)
        assertEquals(10, questions.count { it.card.id in ids })
        assertTrue(questions.all { it.options.size == 4 })

        ExamQuiz.record(db, DeckID.YDS, today, 60)
        ExamQuiz.record(db, DeckID.YDS, today.plusDays(6), 90)
        assertEquals(60, ExamQuiz.thisWeek(db, DeckID.YDS, today))
        // Monday: a new week.
        val monday = today.plusDays(7)
        assertEquals(null, ExamQuiz.thisWeek(db, DeckID.YDS, monday))
        assertEquals(60, ExamQuiz.previous(db, DeckID.YDS, monday))
        assertEquals("Geçen haftadan +15 puan", ExamQuiz.change(75, 60))
        assertEquals("Bu hafta %75 · geçen hafta %60", ExamQuiz.cardLine(75, 60))
    }

    @Test fun purchaseTurnsTheGoalToYds() {
        Goal.save(DeckID.IELTS, null, db)
        YDSPlan.adoptGoal(db, today)
        assertEquals(Goal.Selected(DeckID.YDS, LocalDate.of(2027, 3, 28)), Goal.current(db, today))
    }

    @Test fun afterExamCardOnce() {
        own()
        assertFalse(YDSPlan.afterExamDue(db, march27, false))
        assertTrue(YDSPlan.afterExamDue(db, march29, false))
        YDSPlan.afterExamSeen(db)
        assertFalse(YDSPlan.afterExamDue(db, march29, false))
    }
}
