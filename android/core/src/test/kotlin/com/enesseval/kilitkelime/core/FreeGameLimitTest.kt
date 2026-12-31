package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.db.Migrations
import com.enesseval.kilitkelime.core.db.int
import com.enesseval.kilitkelime.core.games.FreeGameLimit
import com.enesseval.kilitkelime.core.games.Game
import com.enesseval.kilitkelime.core.games.GameResults
import com.enesseval.kilitkelime.core.learning.ProgressReset
import com.enesseval.kilitkelime.core.model.PaywallText
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.dates.AppClock
import java.sql.DriverManager
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/V1_5_PLAN.md §11: two free game rounds a day, only for installs that start with 1.5. */
class FreeGameLimitTest {
    private val zone = ZoneId.of("Europe/Istanbul")
    private val day = LocalDate.of(2027, 1, 4)

    private fun clock(date: LocalDate) = AppClock.fixed(date.atTime(12, 0).atZone(zone).toInstant(), zone)

    private fun newInstall() = TestSupport.database().also { FreeGameLimit.decide(it) }

    private fun finish(db: JdbcSqlDb, game: Game, date: LocalDate = day) = GameResults.record(game, 1, 1, 10, clock(date), db)

    /** A database as 1.4.4 left it (schema 8), updated to the current schema. */
    private fun from144(fill: (JdbcSqlDb) -> Unit): JdbcSqlDb {
        val db = JdbcSqlDb(DriverManager.getConnection("jdbc:sqlite::memory:"))
        Migrations.migrate(db, 0, V144_SCHEMA)
        fill(db)
        assertEquals(V144_SCHEMA, db.int("PRAGMA user_version"))
        Migrations.migrate(db)
        FreeGameLimit.decide(db)
        return db
    }

    @Test fun aNewInstallHasTwoRoundsADay() {
        val db = newInstall()
        assertEquals(2, FreeGameLimit.left(db, day, false))
        assertEquals("Bugün 2 ücretsiz oyunun var", FreeGameLimit.line(2))
        finish(db, Game.MATCH)
        assertEquals(1, FreeGameLimit.left(db, day, false))
        assertEquals("Bugün 1 ücretsiz oyunun kaldı", FreeGameLimit.line(1))
        assertTrue(FreeGameLimit.canStart(db, day, false))
        finish(db, Game.MATCH)
        assertEquals(0, FreeGameLimit.left(db, day, false))
        assertFalse(FreeGameLimit.canStart(db, day, false))
        assertEquals("Bugünkü 2 oyununu bitirdin, yarın yenilenir.", FreeGameLimit.line(0))
    }

    /** The count is one for the four games; nothing of a game's language is kept with it. */
    @Test fun theFourGamesShareTheCount() {
        for (first in Game.entries) for (second in Game.entries) {
            val db = newInstall()
            finish(db, first); finish(db, second)
            assertFalse("$first $second", FreeGameLimit.canStart(db, day, false))
        }
    }

    /** Only a finished round is written, so an unfinished one costs nothing; so do review and puzzle study. */
    @Test fun onlyFinishedGameRoundsCount() {
        val db = newInstall()
        db.transaction {
            com.enesseval.kilitkelime.core.learning.LearningStore.markStudied(day, com.enesseval.kilitkelime.core.games.StreakSource.QUICK_REVIEW, db)
            com.enesseval.kilitkelime.core.learning.LearningStore.markStudied(day, com.enesseval.kilitkelime.core.games.StreakSource.PUZZLE, db)
        }
        assertEquals(2, FreeGameLimit.left(db, day, false))
    }

    @Test fun theNextDayStartsAgainAndTurningTheClockBackGivesNothing() {
        val db = newInstall()
        finish(db, Game.MATCH); finish(db, Game.SENTENCE)
        assertEquals(2, FreeGameLimit.left(db, day.plusDays(1), false))
        finish(db, Game.MATCH, day.plusDays(1))
        // Back to the day before: the later day's count still stands.
        assertEquals(1, FreeGameLimit.left(db, day, false))
        finish(db, Game.MATCH, day)
        assertEquals(0, FreeGameLimit.left(db, day, false))
        assertEquals(0, FreeGameLimit.left(db, day.plusDays(1), false))
        assertEquals(2, FreeGameLimit.left(db, day.plusDays(2), false))
    }

    @Test fun proLiftsTheLimitAndLosingItLeavesNoExtraRounds() {
        val db = newInstall()
        repeat(3) { finish(db, Game.GAP_FILL) }
        assertNull(FreeGameLimit.left(db, day, true))
        assertTrue(FreeGameLimit.canStart(db, day, true))
        assertEquals(0, FreeGameLimit.left(db, day, false))
    }

    @Test fun anUpdateFrom144StaysUnlimited() {
        val cases = mapOf<String, (JdbcSqlDb) -> Unit>(
            "onboarding done" to { db -> Settings.setBool(db, SettingKey.ONBOARDING_DONE, true); Settings.setInt(db, SettingKey.PROGRESS_EPOCH, 1) },
            "a trial record" to { db -> Settings.set(db, SettingKey.TRIAL_START, "1700000000000") },
            "a purchase" to { db -> Settings.setBool(db, SettingKey.IS_PRO, true) },
            "a studied day" to { db -> db.execute("INSERT INTO streak_day (day, source) VALUES ('2026-12-01', 'match')") },
            "a finished game" to { db -> db.execute("INSERT INTO game_result (game, day, score, total, seconds, finished_at) VALUES ('match', '2026-12-01', 3, 3, 60, 0)") },
        )
        for ((name, fill) in cases) {
            val db = from144(fill)
            assertFalse(name, FreeGameLimit.applies(db))
            repeat(5) { finish(db, Game.MATCH) }
            assertNull(name, FreeGameLimit.left(db, day, false))
        }
    }

    @Test fun theDecisionStandsThroughResetAndLaterLaunches() {
        val old = from144 { Settings.setBool(it, SettingKey.ONBOARDING_DONE, true) }
        ProgressReset.reset(old)
        FreeGameLimit.decide(old)
        assertFalse(FreeGameLimit.applies(old))

        val new = newInstall()
        finish(new, Game.MATCH); finish(new, Game.MATCH)
        Settings.setBool(new, SettingKey.ONBOARDING_DONE, true)
        ProgressReset.reset(new)
        FreeGameLimit.decide(new)
        assertTrue(FreeGameLimit.applies(new))
        assertEquals("a reset gives no new rounds", 0, FreeGameLimit.left(new, day, false))
    }

    @Test fun withoutAReadableDecisionThereIsNoLimit() {
        assertNull(FreeGameLimit.left(TestSupport.database(), day, false))
        val db = TestSupport.database()
        Settings.set(db, SettingKey.FREE_GAMES_RULE, "?")
        assertNull(FreeGameLimit.left(db, day, false))
    }

    @Test fun theLimitIsReportedOnceADay() {
        val db = newInstall()
        finish(db, Game.MATCH)
        assertFalse(FreeGameLimit.takeReached(db, day, false))
        finish(db, Game.MATCH)
        assertTrue(FreeGameLimit.takeReached(db, day, false))
        assertFalse(FreeGameLimit.takeReached(db, day, false))
        finish(db, Game.MATCH, day.plusDays(1)); finish(db, Game.MATCH, day.plusDays(1))
        assertTrue(FreeGameLimit.takeReached(db, day.plusDays(1), false))
    }

    @Test fun theProPageForGames() {
        val english = PaywallText.Words()
        assertEquals("Oynamaya devam et", PaywallText.headline(PaywallTrigger.GAMES, english))
        assertEquals("Ücretsizde günde 2 oyun var. Pro ile sınırsız oyna.", PaywallText.GAMES_SUBTITLE)
        val german = com.enesseval.kilitkelime.core.model.Languages.of("de")!!
        val russian = com.enesseval.kilitkelime.core.model.Languages.of("ru")!!
        for (words in listOf(english, PaywallText.Words(listOf(german to 500)), PaywallText.Words(listOf(russian to 500), english = false))) {
            val bullets = PaywallText.bullets(PaywallTrigger.GAMES, words)
            assertEquals("Sınırsız oyun", bullets.first())
            assertTrue(bullets.size <= 4)
        }
        assertTrue("Günde 2 oyun" in PaywallText.day3Free(english, limited = true))
        assertFalse(PaywallText.day3Free(english, limited = true).any { it.startsWith("Sınırsız oyun") })
        assertTrue("Sınırsız oyunlar" in PaywallText.day3Free(english))
    }

    private companion object {
        /** 1.4.4's last migration (v8, the word score). */
        const val V144_SCHEMA = 8
    }
}
