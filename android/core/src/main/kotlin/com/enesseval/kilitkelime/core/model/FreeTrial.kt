package com.enesseval.kilitkelime.core.model

import com.enesseval.kilitkelime.core.dates.AppClock
import com.enesseval.kilitkelime.core.db.Sql
import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.garden.Garden
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.games.Streak
import com.enesseval.kilitkelime.core.learning.CardQueries
import com.enesseval.kilitkelime.core.queries.StatsQueries
import java.time.LocalDate

/**
 * The 72 hours from the first launch. Up to 1.4 they were a free trial (docs/V1_2_PLAN.md §2), and one that is
 * still running is finished: everything is open, and Pro = purchase or a running trial. From 1.5 a new install
 * gets no trial (docs/V1_5_PLAN.md §10); it is only offered Pro once, after the same 72 hours. The latest time
 * seen is kept too, so setting the clock back cannot stretch a trial.
 */
object FreeTrial {
    const val DURATION_MS = 72L * 3600 * 1000
    private const val DAY_MS = 24L * 3600 * 1000

    data class Status(val started: Boolean, val active: Boolean, val remainingMs: Long) {
        /** "Deneme: N gün kaldı": whole days, rounded up (72 h = 3). */
        val daysLeft: Int get() = if (!active) 0 else ((remainingMs + DAY_MS - 1) / DAY_MS).toInt()
        val ended: Boolean get() = started && !active
    }

    /** A new install's first launch is noted for the third day's offer. Installs from before already hold a trial start. */
    fun noteFirstOpen(db: SqlDb, nowMs: Long) {
        if (Settings.string(db, SettingKey.TRIAL_START) != null || Settings.string(db, SettingKey.FIRST_OPEN) != null) return
        if (!Settings.bool(db, SettingKey.ONBOARDING_DONE)) Settings.set(db, SettingKey.FIRST_OPEN, nowMs.toString())
    }

    /** What an earlier version did at the first launch: the app itself starts no trial any more (tests only). */
    fun startIfNeeded(db: SqlDb, nowMs: Long): Boolean {
        if (Settings.string(db, SettingKey.TRIAL_START) != null) return false
        Settings.set(db, SettingKey.TRIAL_START, nowMs.toString())
        Settings.set(db, SettingKey.TRIAL_SEEN, nowMs.toString())
        return true
    }

    /** The trial's state. Time never runs backwards: the later of [nowMs] and the latest time seen counts. */
    fun status(db: SqlDb, nowMs: Long): Status {
        val start = Settings.string(db, SettingKey.TRIAL_START)?.toLongOrNull() ?: return Status(false, false, 0)
        val seen = Settings.string(db, SettingKey.TRIAL_SEEN)?.toLongOrNull() ?: start
        val now = maxOf(nowMs, seen)
        if (now > seen) Settings.set(db, SettingKey.TRIAL_SEEN, now.toString())
        val remaining = start + DURATION_MS - now
        return Status(true, remaining > 0, maxOf(remaining, 0))
    }

    /** Pro for every rule in the app. */
    fun isPro(db: SqlDb, nowMs: Long): Boolean = Settings.bool(db, SettingKey.PURCHASED) || status(db, nowMs).active

    /** When the trial ends (epoch ms), or null when it never started or a purchase makes it moot. Reads only. */
    fun endsAt(db: SqlDb): Long? {
        if (Settings.bool(db, SettingKey.PURCHASED)) return null
        return Settings.string(db, SettingKey.TRIAL_START)?.toLongOrNull()?.plus(DURATION_MS)
    }

    /**
     * The trial has run out and nothing was bought: the cached Pro flag no longer counts. Widgets and the
     * lock screen read this themselves, so they drop Pro speed and themes even if the app is never opened.
     * Reads only; the latest time seen keeps a turned-back clock from reviving the trial.
     */
    fun lapsed(db: SqlDb, nowMs: Long): Boolean {
        val end = endsAt(db) ?: return false
        val seen = Settings.string(db, SettingKey.TRIAL_SEEN)?.toLongOrNull() ?: 0L
        return maxOf(nowMs, seen) >= end
    }

    /**
     * An install from 1.1 has no `PURCHASED` yet: it takes the old Pro cache, which then held the purchase
     * alone. Needs no network, so a buyer opening 1.2 offline for the first time keeps Pro.
     */
    fun migratePurchase(db: SqlDb) {
        if (Settings.string(db, SettingKey.PURCHASED) == null) {
            Settings.setBool(db, SettingKey.PURCHASED, Settings.bool(db, SettingKey.IS_PRO))
        }
    }

    /** Clears the cached Pro flag once the trial lapsed without a purchase; true when it changed (the queue then needs a rebuild). */
    fun dropLapsedPro(db: SqlDb, nowMs: Long): Boolean = lapsed(db, nowMs) && ProEntitlement.cache(false, db)

    /** True once, when the ended trial is first noticed (sends `trial.ended`). */
    fun takeEnded(db: SqlDb, nowMs: Long): Boolean {
        if (!status(db, nowMs).ended || Settings.bool(db, SettingKey.TRIAL_ENDED_SENT)) return false
        Settings.setBool(db, SettingKey.TRIAL_ENDED_SENT, true)
        return true
    }

    /**
     * The one-time Pro offer: the first 72 hours are over (a trial among them too), nothing was bought, it was
     * not on screen yet, and at least one word was studied in those hours.
     */
    fun summaryDue(db: SqlDb, nowMs: Long): Boolean {
        if (Settings.bool(db, SettingKey.PURCHASED) || Settings.bool(db, SettingKey.TRIAL_SUMMARY_SHOWN)) return false
        val from = firstAt(db) ?: return false
        val over = if (Settings.string(db, SettingKey.TRIAL_START) != null) status(db, nowMs).ended else nowMs >= from + DURATION_MS
        return over && studied(db) > 0
    }

    private fun firstAt(db: SqlDb): Long? =
        (Settings.string(db, SettingKey.TRIAL_START) ?: Settings.string(db, SettingKey.FIRST_OPEN))?.toLongOrNull()

    /** Different words answered in the first 72 hours. */
    private fun studied(db: SqlDb): Int {
        val until = firstAt(db)?.plus(DURATION_MS) ?: Long.MAX_VALUE
        return db.int("SELECT COUNT(DISTINCT card_id) FROM review_log WHERE answered_at < ?", listOf(until))
    }

    fun markSummaryShown(db: SqlDb) = Settings.setBool(db, SettingKey.TRIAL_SUMMARY_SHOWN, true)

    /** Counted for the summary while the trial runs. */
    fun noteArchive(db: SqlDb, day: LocalDate, nowMs: Long) {
        if (!status(db, nowMs).active) return
        val days = archiveDays(db)
        if (day.toString() in days) return
        Settings.set(db, SettingKey.TRIAL_ARCHIVE_DAYS, (days + day.toString()).joinToString(","))
    }

    fun notePersonal(db: SqlDb, nowMs: Long) {
        if (!status(db, nowMs).active) return
        Settings.setInt(db, SettingKey.TRIAL_PERSONAL, (Settings.int(db, SettingKey.TRIAL_PERSONAL) ?: 0) + 1)
    }

    private fun archiveDays(db: SqlDb): List<String> =
        Settings.string(db, SettingKey.TRIAL_ARCHIVE_DAYS)?.split(',')?.filter { it.isNotEmpty() } ?: emptyList()

    /** What the learner used in the 3 days, with numbers; zero counts are left out by the screen. */
    data class Summary(
        val archivePuzzles: Int, val personalPuzzles: Int, val ownLists: Int, val examPercent: Int?,
        /** Different words answered so far ("Çalışılan kelime"). */
        val studiedWords: Int = 0,
        /** The streak now ("Gün seri"). */
        val streak: Int = 0,
        /** 1.4: plants in the garden ("Bahçendeki bitki"). */
        val plants: Int = 0,
    ) {
        data class Tile(val value: String, val label: String)

        /** The page's title (docs/V1_5_PLAN.md §10); the page does not open with no word studied. */
        val title: String get() = "3 günde $studiedWords kelime çalıştın."

        /** The number boxes in order; a zero box is left out, except the first two, which always show. */
        fun tiles(): List<Tile> = buildList {
            if (studiedWords > 0) add(Tile("$studiedWords", "Çalışılan kelime"))
            if (streak > 0) add(Tile("$streak", "Gün seri"))
            if (plants > 0) add(Tile("$plants", "Bahçendeki bitki"))
            if (archivePuzzles > 0) add(Tile("$archivePuzzles", "Arşivden bulmaca"))
            if (personalPuzzles > 0) add(Tile("$personalPuzzles", "Sana Özel Bulmaca"))
            if (ownLists > 0) add(Tile("$ownLists", "Kendi listen"))
            if ((examPercent ?: 0) > 0) add(Tile("%$examPercent", "Sınav listesi tamamlandı"))
        }
    }

    fun summary(db: SqlDb, clock: AppClock): Summary {
        val plan = ExamPlan.status(db, clock)
        val percent = plan?.let {
            val filter = CardQueries.deckFilter(listOf(it.exam))
            val total = filter?.let { f -> db.int(Sql("SELECT COUNT(*) FROM card c WHERE ") + f) } ?: 0
            if (total == 0) null else ((total - it.remaining) * 100.0 / total).toInt().coerceIn(0, 100)
        }
        return Summary(
            archiveDays(db).size,
            Settings.int(db, SettingKey.TRIAL_PERSONAL) ?: 0,
            db.int("SELECT COUNT(*) FROM user_list WHERE imported = 0"),
            percent,
            studied(db),
            Streak.status(db, clock, false).current,
            Garden.plants(db, clock.today).size,
        )
    }
}

/**
 * Free learners may open 2 archive puzzles a week (the week starts Monday); Pro opens any
 * (docs/V1_2_PLAN.md §2). A puzzle opened this week, or one already played, opens again at no cost.
 */
object ArchiveQuota {
    const val FREE_PER_WEEK = 2

    /** Days (ISO) whose archive puzzle was opened in [today]'s week. */
    fun used(db: SqlDb, today: LocalDate): List<String> {
        val stored = Settings.string(db, SettingKey.ARCHIVE_QUOTA) ?: return emptyList()
        val parts = stored.split('|', limit = 2)
        if (parts[0] != StatsQueries.weekStart(today).toString()) return emptyList()
        return parts.getOrElse(1) { "" }.split(',').filter { it.isNotEmpty() }
    }

    fun left(db: SqlDb, today: LocalDate, isPro: Boolean): Int =
        if (isPro) Int.MAX_VALUE else maxOf(0, FREE_PER_WEEK - used(db, today).size)

    fun canOpen(db: SqlDb, today: LocalDate, day: LocalDate, isPro: Boolean, alreadyPlayed: Boolean): Boolean {
        if (isPro || alreadyPlayed) return true
        val used = used(db, today)
        return day.toString() in used || used.size < FREE_PER_WEEK
    }

    /** Spends one of the week's two on [day] (nothing when it is already counted, or Pro). */
    fun consume(db: SqlDb, today: LocalDate, day: LocalDate, isPro: Boolean) {
        if (isPro) return
        val days = used(db, today)
        if (day.toString() in days) return
        Settings.set(db, SettingKey.ARCHIVE_QUOTA, StatsQueries.weekStart(today).toString() + "|" + (days + day.toString()).joinToString(","))
    }
}
