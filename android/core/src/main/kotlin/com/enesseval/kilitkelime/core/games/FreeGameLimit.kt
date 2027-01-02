package com.enesseval.kilitkelime.core.games

import com.enesseval.kilitkelime.core.db.SqlDb
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import java.time.LocalDate

/**
 * Learners without Pro finish 2 rounds a day of Eşleştir, Kelime Avı, Cümle Kur and Boşluğu Doldur, the four and
 * every language together (docs/V1_5_PLAN.md §11). The same for who had the app before 1.5.
 */
object FreeGameLimit {
    const val DAILY = 2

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

    /** Rounds left today, or null with Pro. */
    fun left(db: SqlDb, today: LocalDate, isPro: Boolean): Int? =
        if (isPro) null else maxOf(0, DAILY - counted(db, today).second)

    fun canStart(db: SqlDb, today: LocalDate, isPro: Boolean): Boolean = left(db, today, isPro) != 0

    /** True once a day, when the last free round has been finished (`game.limitReached`). */
    fun takeReached(db: SqlDb, today: LocalDate, isPro: Boolean): Boolean {
        if (left(db, today, isPro) != 0) return false
        val day = counted(db, today).first.toString()
        if (Settings.string(db, SettingKey.FREE_GAMES_LIMIT_SENT) == day) return false
        Settings.set(db, SettingKey.FREE_GAMES_LIMIT_SENT, day)
        return true
    }

    /** The line over the games, without Pro. */
    fun line(left: Int): String = when {
        left >= DAILY -> "Bugün $DAILY ücretsiz oyunun var"
        left > 0 -> "Bugün $left ücretsiz oyunun kaldı"
        else -> "Bugünkü $DAILY oyununu bitirdin, yarın yenilenir."
    }
}
