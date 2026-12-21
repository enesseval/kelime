package com.enesseval.kilitkelime.core.learning

import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.db.query

/**
 * Which words a round takes (docs/V1_4_3_PLAN.md §10.2): 70 % from the lowest scores, 30 % from the higher
 * ones (score 4 and up, the longest unseen first). Equal scores: the longest unseen first, then random.
 * Words of the last two rounds come last, so they return only when the pool is too small.
 */
object RoundPicker {
    /** A word the round may take; [seen] is when it was last shown or answered (0 when never). */
    data class Entry(val id: String, val score: Int, val seen: Long)

    const val AVOID_ROUNDS = 2
    private const val HIGH_PERCENT = 30

    /** Score and last time seen of [ids] (a card without a row: score 1, never seen). */
    fun entries(db: SqlDb, ids: Collection<String>): List<Entry> {
        if (ids.isEmpty()) return emptyList()
        val scores = HashMap<String, Pair<Int, Long>>()
        db.query("SELECT card_id AS id, score, COALESCE(last_shown_at, 0) AS shown FROM card_state") {
            scores[it.requireString("id")] = (it.int("score") ?: WordScore.START) to (it.long("shown") ?: 0L)
        }
        val answered = HashMap<String, Long>()
        db.query("SELECT card_id AS id, MAX(answered_at) AS at FROM review_log GROUP BY card_id") {
            answered[it.requireString("id")] = it.long("at") ?: 0L
        }
        return ids.map { id ->
            val (score, shown) = scores[id] ?: (WordScore.START to 0L)
            Entry(id, score, maxOf(shown, answered[id] ?: 0L))
        }
    }

    /**
     * Every entry in the order a round takes them: the first N are the N-word round. Words outside [avoid] come
     * before the ones in it; in each part, every tenth place pattern gives 7 low and 3 high words, and a side
     * that runs out is filled from the other.
     */
    fun ranked(pool: List<Entry>, avoid: Set<String>, rng: RandomSource): List<String> =
        part(pool.filter { it.id !in avoid }, rng) + part(pool.filter { it.id in avoid }, rng)

    private fun part(pool: List<Entry>, rng: RandomSource): List<String> {
        val low = ArrayDeque(pool.filter { it.score < WordScore.HIGH_FROM }.shuffledWith(rng).sortedWith(compareBy({ it.score }, { it.seen })))
        val high = ArrayDeque(pool.filter { it.score >= WordScore.HIGH_FROM }.shuffledWith(rng).sortedBy { it.seen })
        val result = mutableListOf<String>()
        var i = 0
        while (low.isNotEmpty() || high.isNotEmpty()) {
            val wantHigh = ((i + 1) * HIGH_PERCENT) / 100 > (i * HIGH_PERCENT) / 100
            val next = when {
                high.isEmpty() -> low.removeFirst()
                low.isEmpty() -> high.removeFirst()
                wantHigh -> high.removeFirst()
                else -> low.removeFirst()
            }
            result += next.id
            i++
        }
        return result
    }

    /** The round's words, mixed so the weaker ones do not all come first. */
    fun pick(pool: List<Entry>, count: Int, avoid: Set<String>, rng: RandomSource): List<String> =
        ranked(pool, avoid, rng).take(count).shuffledWith(rng)
}
