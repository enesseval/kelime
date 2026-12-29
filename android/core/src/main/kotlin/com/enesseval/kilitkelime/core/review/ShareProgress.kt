package com.enesseval.kilitkelime.core.review

import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.core.dates.AppClock
import com.enesseval.kilitkelime.core.dates.addingDays
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.games.Streak
import com.enesseval.kilitkelime.core.learning.UserLists
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.Goal
import com.enesseval.kilitkelime.core.model.Preferences
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.queries.DeckQueries
import com.enesseval.kilitkelime.core.queries.StatsQueries
import java.time.LocalDate
import kotlinx.serialization.json.Json

/** The numbers a round can move; taken when it starts and again on its result. */
data class ShareSnapshot(
    val streak: Int = 0,
    val studiedToday: Boolean = false,
    val learned: Int = 0,
    /** The selected exam list ("YDS"), if any, and how much of it is learned. */
    val exam: String? = null,
    val examLearned: Int = 0,
    /** Own lists of at least [ShareMomentPolicy.MIN_LIST] words, all learned: id → (title, words). */
    val doneLists: Map<String, Pair<String, Int>> = emptyMap(),
)

/** Reads the database for the share moments and keeps what the rules remember (§2). */
object ShareProgress {
    fun snapshot(db: SqlDb, clock: AppClock, isPro: Boolean): ShareSnapshot {
        val streak = Streak.status(db, clock, isPro)
        // The exam goal; without one, YDS when its list is on.
        val exam = Goal.current(db, clock.today)?.exam ?: DeckID.YDS.takeIf { it in Preferences.load(db).enabledDecks }
        return ShareSnapshot(
            streak = streak.current,
            studiedToday = streak.studiedToday,
            learned = db.int("SELECT COUNT(*) FROM card_state s JOIN card c ON c.id = s.card_id WHERE s.state = 'learned' AND ${Learning.LANGUAGE_C}"),
            exam = exam?.raw,
            examLearned = exam?.let { e -> DeckQueries.progress(db).firstOrNull { it.deck == e }?.learned } ?: 0,
            doneLists = UserLists.summaries(db)
                .filter { it.total >= ShareMomentPolicy.MIN_LIST && it.learned == it.total }
                .associate { it.id to (it.list.title to it.total) },
        )
    }

    /** What happened between the two snapshots. */
    fun candidates(before: ShareSnapshot, after: ShareSnapshot): List<ShareCandidate> = buildList {
        // At the end of the day's first counted study.
        if (!before.studiedToday && after.studiedToday && after.streak in ShareMomentPolicy.STREAKS) {
            add(ShareCandidate(ShareMoment.STREAK, after.streak))
        }
        for ((id, list) in after.doneLists) {
            if (id !in before.doneLists) add(ShareCandidate(ShareMoment.LIST_DONE, list.second, list.first, id))
        }
        val exam = after.exam
        if (exam != null && exam == before.exam) {
            crossed(ShareMomentPolicy.EXAM_WORDS, before.examLearned, after.examLearned)?.let { add(ShareCandidate(ShareMoment.EXAM, it, exam)) }
        }
        crossed(ShareMomentPolicy.WORDS, before.learned, after.learned)?.let { add(ShareCandidate(ShareMoment.WORDS, it)) }
    }

    /** A round of at least ten words, every one right. */
    fun round(correct: Int, total: Int): ShareCandidate? =
        ShareCandidate(ShareMoment.ROUND, total).takeIf { total >= ShareMomentPolicy.MIN_ROUND && correct == total }

    /** The week of the summary: at least 3 study days and 10 new words. */
    fun weekly(db: SqlDb, weekStart: LocalDate, learned: Int): ShareCandidate? {
        val days = Streak.studiedDays(db, weekStart, weekStart.addingDays(6)).size
        return ShareCandidate(ShareMoment.WEEKLY, learned)
            .takeIf { days >= ShareMomentPolicy.MIN_WEEK_DAYS && learned >= ShareMomentPolicy.MIN_WEEK_WORDS }
    }

    /** The highest threshold passed just now. */
    private fun crossed(thresholds: List<Int>, before: Int, after: Int): Int? = thresholds.lastOrNull { it in (before + 1)..after }

    private val json = Json { ignoreUnknownKeys = true }

    fun load(db: SqlDb): ShareState = Settings.string(db, SettingKey.SHARE_STATE)
        ?.let { runCatching { json.decodeFromString(ShareState.serializer(), it) }.getOrNull() } ?: ShareState()

    fun save(state: ShareState, db: SqlDb) = Settings.set(db, SettingKey.SHARE_STATE, json.encodeToString(ShareState.serializer(), state))

    /** "Paylaşım önerileri", on unless switched off. */
    fun enabled(db: SqlDb): Boolean = Settings.string(db, SettingKey.SHARE_SUGGESTIONS) != "0"

    fun setEnabled(enabled: Boolean, db: SqlDb) = Settings.setBool(db, SettingKey.SHARE_SUGGESTIONS, enabled)

    /** Decides for [candidates] and keeps the result. */
    fun ask(
        candidates: List<ShareCandidate>, db: SqlDb, today: LocalDate, installDay: LocalDate, paywallShownToday: Boolean,
    ): ShareCandidate? {
        if (candidates.isEmpty()) return null
        // Never on the day of the goal card (§4.2).
        if (Settings.string(db, SettingKey.GOAL_CARD_DAY) == today.toString()) return null
        val decision = ShareMomentPolicy.decide(
            candidates, load(db),
            ShareMomentPolicy.Context(
                today, installDay, enabled(db), paywallShownToday,
                ratingAskedToday = Settings.string(db, SettingKey.REVIEW_PROMPT_LAST) == today.toString(),
            ),
        )
        save(decision.state, db)
        return decision.ask
    }
}
