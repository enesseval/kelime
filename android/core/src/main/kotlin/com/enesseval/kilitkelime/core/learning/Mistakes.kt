package com.enesseval.kilitkelime.core.learning

import com.enesseval.kilitkelime.core.dates.AppClock
import com.enesseval.kilitkelime.core.dates.addingDays
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.db.query
import com.enesseval.kilitkelime.core.model.ReviewSource
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import java.time.LocalDate

/**
 * "Zorlandığın kelimeler" (docs/V1_4_3_PLAN.md §6, merged on 22.12 with the struggling state): the words
 * marked struggling plus those a wrong answer put in, worked out from `review_log` (and the crossword hints, which
 * have no row there): a wrong answer puts a word in; correct answers on two different days after the last
 * wrong one take it out.
 */
object Mistakes {
    const val MAX_ROUND = 15
    const val FREE_LIMIT = 10
    /** Bugün's card from this many words. */
    const val CARD_MIN = 3
    const val IMPORT_DAYS = 30

    data class Item(val cardID: String, val entered: Long, val lastWrong: Long)

    private data class Answer(val cardID: String, val at: Long, val day: String, val correct: Boolean, val source: String)

    /** A widget quiz answer does not put a word in, but a wrong one starts its count over. */
    private val entering = setOf(
        ReviewSource.QUICK_REVIEW, ReviewSource.PUZZLE, ReviewSource.WORD_HUNT, ReviewSource.MATCH, ReviewSource.SENTENCE, ReviewSource.GAP_FILL, ReviewSource.EXAM_QUIZ,
    ).map { it.raw }.toSet()

    /** Set once: the update takes in the wrong answers of the 30 days before it. */
    fun ensureSince(db: SqlDb, today: LocalDate) {
        if (Settings.date(db, SettingKey.MISTAKES_SINCE) == null) Settings.setDate(db, SettingKey.MISTAKES_SINCE, today.addingDays(-IMPORT_DAYS))
    }

    /** A crossword word opened with a hint. */
    fun hint(cardID: String, clock: AppClock, db: SqlDb) {
        val line = "$cardID\t${clock.now.toEpochMilli()}\t${clock.today}"
        val kept = hints(db).takeLast(199).map { "${it.cardID}\t${it.at}\t${it.day}" }
        Settings.set(db, SettingKey.MISTAKE_HINTS, (kept + line).joinToString("\n"))
    }

    private fun hints(db: SqlDb): List<Answer> = Settings.string(db, SettingKey.MISTAKE_HINTS)?.split("\n").orEmpty().mapNotNull {
        val parts = it.split("\t")
        val at = parts.getOrNull(1)?.toLongOrNull()
        if (parts.size != 3 || at == null) null else Answer(parts[0], at, parts[2], false, ReviewSource.PUZZLE.raw)
    }

    /** Every word in the list (struggling state ∪ the §6.1 rule), the last wrong one first. */
    fun all(db: SqlDb): List<Item> {
        val rule = byRule(db)
        val known = rule.mapTo(HashSet()) { it.cardID }
        val marked = db.query(
            "SELECT s.card_id AS card, COALESCE(s.last_shown_at, 0) AS at FROM card_state s JOIN card c ON c.id = s.card_id WHERE s.state = 'struggling' AND ${German.UNLOCKED_C}",
        ) { it.requireString("card") to (it.long("at") ?: 0L) }.filter { it.first !in known }.map { Item(it.first, it.second, it.second) }
        return (rule + marked).sortedByDescending { it.lastWrong }
    }

    /** Only the §6.1 rule, without the words marked struggling. */
    fun byRule(db: SqlDb): List<Item> {
        val since = Settings.date(db, SettingKey.MISTAKES_SINCE)?.toString() ?: ""
        val answers = db.query(
            """SELECT r.card_id AS card, r.answered_at AS at, r.answered_on AS day, r.correct AS correct, r.source AS source
               FROM review_log r JOIN card c ON c.id = r.card_id WHERE r.answered_on >= ? AND ${German.UNLOCKED_C}""",
            listOf(since),
        ) { Answer(it.requireString("card"), it.long("at") ?: 0, it.requireString("day"), (it.long("correct") ?: 0) != 0L, it.string("source") ?: "") }
        val hinted = hints(db).filter { it.day >= since && db.query("SELECT 1 FROM card c WHERE c.id = ? AND ${German.UNLOCKED_C}", listOf(it.cardID)) { true }.isNotEmpty() }
        val list = HashMap<String, Item>()
        val right = HashMap<String, MutableSet<String>>()
        for (a in (answers + hinted).sortedBy { it.at }) {
            val item = list[a.cardID]
            if (a.correct) {
                if (item == null) continue
                val days = right.getOrPut(a.cardID) { mutableSetOf() }
                days += a.day
                if (days.size >= 2) {
                    list.remove(a.cardID)
                    right.remove(a.cardID)
                }
            } else {
                if (item == null && a.source !in entering) continue
                list[a.cardID] = Item(a.cardID, item?.entered ?: a.at, a.at)
                right.remove(a.cardID)
            }
        }
        return list.values.sortedByDescending { it.lastWrong }
    }

    /** The order of the list screen: as the words came in; without Pro the first ten are open. */
    fun byEntry(items: List<Item>): List<Item> = items.sortedWith(compareBy<Item> { it.entered }.thenBy { it.cardID })

    /** A round's words: at most 15, the last wrong first; without Pro only out of the oldest 10. */
    fun round(items: List<Item>, isPro: Boolean): List<String> =
        (if (isPro) items else byEntry(items).take(FREE_LIMIT)).sortedByDescending { it.lastWrong }.take(MAX_ROUND).map { it.cardID }

    /**
     * §10.2: the lowest scores first, then the longest unseen; words of the last two rounds come last, so a short
     * list still fills a round. Only this list's words.
     */
    fun round(items: List<Item>, isPro: Boolean, db: SqlDb): List<String> {
        val open = if (isPro) items else byEntry(items).take(FREE_LIMIT)
        val entries = RoundPicker.entries(db, open.map { it.cardID })
        val avoid = com.enesseval.kilitkelime.core.review.QuickReview.recentRounds(db)
        val ordered = entries.sortedWith(compareBy({ it.id in avoid }, { it.score }, { it.seen }))
        return ordered.take(MAX_ROUND).map { it.id }
    }

    /** "{d}/{N} doğru · {k} kelime listeden çıktı". */
    fun summary(correct: Int, total: Int, removed: Int): String =
        "$correct/$total doğru" + if (removed > 0) " · $removed kelime listeden çıktı" else ""

    /** Said once, at the end of the first round on a list past the free ten. */
    fun takeCapNotice(count: Int, isPro: Boolean, db: SqlDb): String? {
        if (isPro || count <= FREE_LIMIT || Settings.bool(db, SettingKey.MISTAKES_CAP_SHOWN)) return null
        Settings.setBool(db, SettingKey.MISTAKES_CAP_SHOWN, true)
        return "$count zorlandığın kelime var, ilk 10'unu çalışıyorsun."
    }
}
