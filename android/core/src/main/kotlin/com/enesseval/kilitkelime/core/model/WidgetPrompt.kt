package com.enesseval.kilitkelime.core.model

import java.time.LocalDate

/** Bugün's "add the widget" reminder (docs/SYNC.md, 2026-12-25 §2). */
object WidgetPrompt {
    const val TITLE = "Kelimeler kilit ekranına gelmiyor"
    const val BODY = "Uygulamadan tam verim almak için widget'ı ekle. 30 saniye sürer, bahçene de özel bir çiçek gelir."
    const val BUTTON = "Ekle"
    const val ADDED_BUTTON = "Ekledim"

    /** [first] and [second] are the days the card was given; [dismissed] the day of the last ×; [added] "Ekledim". */
    data class State(val first: LocalDate? = null, val second: LocalDate? = null, val dismissed: LocalDate? = null, val added: Boolean = false)

    /** Two different days: the first eligible one, then the first opening at least two days later. */
    fun visible(today: LocalDate, state: State, onboardingDone: Boolean, hasWidget: Boolean): Boolean = when {
        !onboardingDone || hasWidget || state.added || state.dismissed == today -> false
        state.first == null || state.first == today -> true
        state.second != null -> state.second == today
        else -> today >= state.first.plusDays(2)
    }

    /** The state once the card has been on screen today. */
    fun shown(today: LocalDate, state: State): State = when {
        state.first == null -> state.copy(first = today)
        state.first == today || state.second != null -> state
        else -> state.copy(second = today)
    }
}

/** The "Kilit çiçeği" given once for adding the widget (§3). */
object LockFlower {
    /** Once: the first time there is a widget; it is kept when the widget goes. */
    fun earns(earned: Boolean, hasWidget: Boolean): Boolean = !earned && hasWidget

    /** Its place in [com.enesseval.kilitkelime.core.garden.GardenLayout.spot]; no card has this id. */
    const val ID = "widget.lock"
    const val TITLE = "Bahçene Kilit çiçeği geldi"
    const val BODY = "Widget'ı eklediğin için. Bu çiçek hiç susamaz."
    const val GO = "Bahçeme git"
    const val CLOSE = "Kapat"
    const val TOAST = "Kilit çiçeği · Widget'ı eklediğin için"
}
