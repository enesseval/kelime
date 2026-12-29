package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.dates.AppClock
import com.enesseval.kilitkelime.core.games.StreakSource
import com.enesseval.kilitkelime.core.learning.LearningStore
import com.enesseval.kilitkelime.core.model.FreeTrial
import com.enesseval.kilitkelime.core.model.Preferences
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.review.ReminderAskRule
import com.enesseval.kilitkelime.core.review.ReviewPrompt
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/V1_4_PLAN.md §8.4: the debug day shift moves every rule that reads [AppClock.system]. */
class DayShiftTest {
    @After fun back() { AppClock.debugOffsetDays = 0 }

    @Test fun theClockRunsAheadByWholeDays() {
        val real = java.time.LocalDate.now()
        AppClock.debugOffsetDays = 3
        assertEquals(real.plusDays(3), AppClock.system.today)
        AppClock.debugOffsetDays = 0
        assertEquals(real, AppClock.system.today)
    }

    @Test fun trialEndsAndItsSummaryIsDueAfterThreeShiftedDays() {
        val db = TestSupport.database()
        FreeTrial.startIfNeeded(db, AppClock.system.now.toEpochMilli())
        Settings.setBool(db, SettingKey.IS_PRO, true)
        db.execute("INSERT INTO review_log (card_id, answered_on, answered_at, source, correct) VALUES ('a', '2027-01-01', ?, 'quickReview', 1)", listOf(AppClock.system.now.toEpochMilli()))
        assertTrue(FreeTrial.status(db, AppClock.system.now.toEpochMilli()).active)
        assertFalse(FreeTrial.summaryDue(db, AppClock.system.now.toEpochMilli()))

        AppClock.debugOffsetDays = 3
        val now = AppClock.system.now.toEpochMilli()
        assertTrue(FreeTrial.status(db, now).ended)
        assertTrue(FreeTrial.summaryDue(db, now))
        // The cached Pro flag no longer counts once the trial has lapsed.
        assertFalse(Preferences.load(db).isPro)
        assertTrue(FreeTrial.takeEnded(db, now))
    }

    @Test fun theReminderCardComesBackOnTheThirdAndSeventhStudiedDay() {
        val db = TestSupport.database()
        val firstDay = java.time.LocalDate.now()
        val askedOn = mutableListOf<Int>()
        var asks = 1 // the first card came after the first round
        for (day in 1..8) {
            AppClock.debugOffsetDays = (day - 1).toLong()
            LearningStore.markStudied(AppClock.system.today, StreakSource.QUICK_REVIEW, db)
            assertEquals(firstDay.plusDays((day - 1).toLong()), AppClock.system.today)
            val studied = ReviewPrompt.studiedDays(db)
            assertEquals(day, studied)
            if (ReminderAskRule.shouldAsk(asks, studied, askedToday = false, reminderSet = false, permissionDenied = false)) {
                askedOn += day
                asks++
            }
        }
        assertEquals(listOf(3, 7), askedOn)
    }
}
