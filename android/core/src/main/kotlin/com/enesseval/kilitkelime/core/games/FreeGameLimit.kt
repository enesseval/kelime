package com.enesseval.kilitkelime.core.games

import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import java.time.LocalDate

/**
 * Free learners finish 2 rounds a day of Eşleştir, Kelime Avı, Cümle Kur and Boşluğu Doldur, the four and every
 * language together (docs/V1_5_PLAN.md §11). Only for installs that start with 1.5: who had the app before stays
 * unlimited. Without a stored decision, or one that can't be read, there is no limit.
 */
object FreeGameLimit {
    const val DAILY = 2
    private const val LIMITED = "limit"
    private const val UNLIMITED = "unlimited"

    /**
     * Once, at the first launch of 1.5, before the first-launch screens and before anything else writes. A finished
     * first launch, any progress, a trial or a purchase of an earlier version means the learner was here before.
     */
    fun decide(db: SqlDb) {
        if (Settings.string(db, SettingKey.FREE_GAMES_RULE) != null) return
        val before = Settings.bool(db, SettingKey.ONBOARDING_DONE) || Settings.bool(db, SettingKey.IS_PRO) ||
            Settings.bool(db, SettingKey.PURCHASED) || Settings.string(db, SettingKey.TRIAL_START) != null ||
            PROGRESS.any { db.int("SELECT EXISTS(SELECT 1 FROM $it)") != 0 }
        Settings.set(db, SettingKey.FREE_GAMES_RULE, if (before) UNLIMITED else LIMITED)
    }

    private val PROGRESS = listOf("review_log", "card_state", "streak_day", "game_result", "puzzle_progress", "user_list")

    /** This install is one the limit is for (Pro still lifts it). */
    fun applies(db: SqlDb): Boolean =
        runCatching { Settings.string(db, SettingKey.FREE_GAMES_RULE) == LIMITED }.getOrDefault(false)

    /** Developer switch: "behave like a new learner" (debug builds only). The day's rounds start over. */
    fun force(db: SqlDb, limited: Boolean) {
        Settings.set(db, SettingKey.FREE_GAMES_RULE, if (limited) LIMITED else UNLIMITED)
        Settings.set(db, SettingKey.FREE_GAMES_DAY, null)
        Settings.set(db, SettingKey.FREE_GAMES_LIMIT_SENT, null)
    }

    /**
     * The day the count belongs to and the rounds finished in it. The day never goes back: with the clock turned
     * back, the later day stored still counts, so no new rounds appear.
     */
    private fun counted(db: SqlDb, today: LocalDate): Pair<LocalDate, Int> {
        val parts = Settings.string(db, SettingKey.FREE_GAMES_DAY)?.split('|') ?: return today to 0
        val day = runCatching { LocalDate.parse(parts[0]) }.getOrNull() ?: return today to 0
        return if (day < today) today to 0 else day to (parts.getOrNull(1)?.toIntOrNull() ?: 0)
    }

    /** A finished round of one of the four games. Counted for everyone, so a Pro that ends today leaves no extra ones. */
    fun count(db: SqlDb, today: LocalDate) {
        val (day, rounds) = counted(db, today)
        Settings.set(db, SettingKey.FREE_GAMES_DAY, "$day|${rounds + 1}")
    }

    /** Rounds left today, or null when there is no limit (Pro, an earlier learner). */
    fun left(db: SqlDb, today: LocalDate, isPro: Boolean): Int? =
        if (isPro || !applies(db)) null else maxOf(0, DAILY - counted(db, today).second)

    fun canStart(db: SqlDb, today: LocalDate, isPro: Boolean): Boolean = left(db, today, isPro) != 0

    /** True once a day, when the last free round has been finished (`game.limitReached`). */
    fun takeReached(db: SqlDb, today: LocalDate, isPro: Boolean): Boolean {
        if (left(db, today, isPro) != 0) return false
        val day = counted(db, today).first.toString()
        if (Settings.string(db, SettingKey.FREE_GAMES_LIMIT_SENT) == day) return false
        Settings.set(db, SettingKey.FREE_GAMES_LIMIT_SENT, day)
        return true
    }

    /** The line over the games, for a learner the limit is for. */
    fun line(left: Int): String = when {
        left >= DAILY -> "Bugün $DAILY ücretsiz oyunun var"
        left > 0 -> "Bugün $left ücretsiz oyunun kaldı"
        else -> "Bugünkü $DAILY oyununu bitirdin, yarın yenilenir."
    }
}
