package com.enesseval.kilitkelime.core.games

import com.enesseval.kilitkelime.core.db.Sql
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.db.query
import com.enesseval.kilitkelime.core.learning.CardQueries
import com.enesseval.kilitkelime.core.learning.OptionStyle
import com.enesseval.kilitkelime.core.learning.RandomSource
import com.enesseval.kilitkelime.core.learning.shuffledWith
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.queries.StatsQueries
import java.time.LocalDate

/** The weekly mini exam (docs/V1_4_3_PLAN.md §8.4): an English word, four Turkish meanings, no clock. */
object ExamQuiz {
    const val SIZE = 20
    private const val LEARNED = 10

    data class Question(val card: Card, val options: List<String>, val answerIndex: Int)
    data class Result(val week: LocalDate, val exam: DeckID, val percent: Int)

    /** 10 learned and 10 never seen words of the exam's list; one side short is filled from the other, then the rest. */
    fun questions(db: SqlDb, rng: RandomSource, exam: DeckID): List<Question> {
        if (!com.enesseval.kilitkelime.core.learning.Learning.english(db)) return emptyList()
        val filter = CardQueries.deckFilter(listOf(exam)) ?: return emptyList()
        fun ids(state: String) = db.query(
            Sql("SELECT c.id AS id FROM card c LEFT JOIN card_state s ON s.card_id = c.id WHERE ") + filter + Sql(" AND $state ORDER BY c.id"),
        ) { it.requireString("id") }.shuffledWith(rng)
        val learned = ids("s.state = 'learned'")
        val unseen = ids("COALESCE(s.state, 'new') = 'new'")
        var chosen = learned.take(LEARNED) + unseen.take(SIZE - LEARNED)
        chosen = chosen + (learned.drop(LEARNED) + unseen.drop(SIZE - LEARNED)).take(SIZE - chosen.size)
        if (chosen.size < SIZE) chosen = chosen + ids("COALESCE(s.state, 'new') NOT IN ('new', 'learned')").take(SIZE - chosen.size)
        val cards = CardQueries.cards(chosen, db).associateBy { it.id }
        val pools = HashMap<String, List<Card>>()
        return chosen.shuffledWith(rng).mapNotNull { id ->
            val card = cards[id] ?: return@mapNotNull null
            val pool = pools.getOrPut(card.pos.raw) { db.query("SELECT * FROM card WHERE pos = ? AND ${com.enesseval.kilitkelime.core.model.CardLang.ENGLISH} ORDER BY id", listOf(card.pos), Card::from) }
            question(card, pool, rng)
        }
    }

    private fun question(card: Card, pool: List<Card>, rng: RandomSource): Question? {
        val answer = card.primaryMeaning
        val taken = Card.normalizedMeanings(card.tr).toMutableSet()
        val wrong = mutableListOf<String>()
        // Other cards of the same part of speech, never one sharing a meaning.
        for (other in pool.shuffledWith(rng)) {
            if (wrong.size == 3) break
            val meanings = Card.normalizedMeanings(other.tr)
            if (other.id == card.id || meanings.intersect(taken).isNotEmpty()) continue
            wrong += other.primaryMeaning
            taken += meanings
        }
        if (wrong.size < 3) return null
        val options = (wrong + answer).shuffledWith(rng)
        return Question(card, OptionStyle.display(options, turkish = true), options.indexOf(answer))
    }

    fun week(today: LocalDate): LocalDate = StatsQueries.weekStart(today)

    private fun results(db: SqlDb): List<Result> = Settings.string(db, SettingKey.EXAM_QUIZ_RESULTS)?.split("\n").orEmpty().mapNotNull {
        val parts = it.split("\t")
        val week = runCatching { LocalDate.parse(parts.getOrNull(0)) }.getOrNull()
        val exam = DeckID.fromRaw(parts.getOrNull(1))
        val percent = parts.getOrNull(2)?.toIntOrNull()
        if (week == null || exam == null || percent == null) null else Result(week, exam, percent)
    }

    /** This week's first result, if the week has one. */
    fun thisWeek(db: SqlDb, exam: DeckID, today: LocalDate): Int? = results(db).firstOrNull { it.exam == exam && it.week == week(today) }?.percent

    /** The last result of an earlier week. */
    fun previous(db: SqlDb, exam: DeckID, today: LocalDate): Int? =
        results(db).filter { it.exam == exam && it.week < week(today) }.maxByOrNull { it.week }?.percent

    /** Only the week's first result is kept. */
    fun record(db: SqlDb, exam: DeckID, today: LocalDate, percent: Int) {
        if (thisWeek(db, exam, today) != null) return
        val lines = results(db).takeLast(59) + Result(week(today), exam, percent)
        Settings.set(db, SettingKey.EXAM_QUIZ_RESULTS, lines.joinToString("\n") { "${it.week}\t${it.exam.raw}\t${it.percent}" })
    }

    fun percent(correct: Int, total: Int): Int = if (total == 0) 0 else Math.round(correct * 100.0 / total).toInt()

    /** Bugün's line under the exam card. */
    fun cardLine(thisWeek: Int?, previous: Int?): String = when {
        thisWeek == null -> "Bu haftanın mini denemesi · $SIZE soru"
        previous == null -> "Bu hafta %$thisWeek"
        else -> "Bu hafta %$thisWeek · geçen hafta %$previous"
    }

    fun change(percent: Int, previous: Int?): String =
        if (previous == null) "İlk denemen. Sonraki haftalar bununla karşılaştırılır."
        else if (percent == previous) "Geçen haftayla aynı"
        else "Geçen haftadan ${if (percent > previous) "+" else ""}${percent - previous} puan"
}
