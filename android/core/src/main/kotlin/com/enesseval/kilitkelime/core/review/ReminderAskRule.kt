package com.enesseval.kilitkelime.core.review

/**
 * When the reminder card is shown at the end of a round (docs/V1_4_PLAN.md §2): after the first finished
 * round, again on the 3rd and then the 7th studied day, three times at most.
 */
object ReminderAskRule {
    val STUDY_DAYS = listOf(1, 3, 7)

    fun shouldAsk(asks: Int, studiedDays: Int, askedToday: Boolean, reminderSet: Boolean, permissionDenied: Boolean): Boolean {
        if (reminderSet || permissionDenied || askedToday) return false
        val from = STUDY_DAYS.getOrNull(asks) ?: return false
        return studiedDays >= from
    }
}
