package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.review.ReminderAskRule
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ReminderAskRuleTest {
    private fun ask(asks: Int, days: Int, today: Boolean = false, set: Boolean = false, denied: Boolean = false) =
        ReminderAskRule.shouldAsk(asks, days, today, set, denied)

    @Test fun firstThirdAndSeventhStudiedDay() {
        assertTrue(ask(0, 1))
        assertFalse(ask(1, 2))
        assertTrue(ask(1, 3))
        assertFalse(ask(2, 6))
        assertTrue(ask(2, 7))
        assertFalse(ask(3, 30))
    }

    @Test fun neverTwiceADayAfterADenialOrWithAReminder() {
        assertFalse(ask(1, 9, today = true))
        assertFalse(ask(0, 1, denied = true))
        assertFalse(ask(0, 1, set = true))
    }
}
