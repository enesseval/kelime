package com.enesseval.kilitkelime.lock

import android.content.Context
import com.enesseval.kilitkelime.KilitKelimeApp
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.analytics.WidgetUsage
import com.enesseval.kilitkelime.core.model.LockFlower
import com.enesseval.kilitkelime.data.LockSettings
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.filterNotNull
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch

/**
 * "Widget var" (docs/SYNC.md, 2026-12-25 §2): a home-screen widget, the lock-screen wallpaper word, or the
 * lock-screen notification the learner turned on. The home screen is read again each time the app comes to
 * the front; the other two follow the settings.
 */
object WidgetPresence {
    /** Null until the home screen has been asked. */
    private val homeWidget = MutableStateFlow<Boolean?>(null)

    fun refresh(context: Context) {
        homeWidget.value = WidgetUsage.installedFamily(context) != null
    }

    fun flow(app: KilitKelimeApp) = combine(homeWidget.filterNotNull(), app.model.prefs.flow) { home, settings -> home || lockSurface(app, settings) }

    private fun lockSurface(app: KilitKelimeApp, settings: LockSettings): Boolean =
        (settings.wallpaperEnabled && app.lockScreen.wallpaperSupported()) || (settings.notificationEnabled && WordNotification.canPost(app))

    /** Gives the Kilit çiçeği the first time "widget var" is true; it stays when the widget goes. */
    fun watch(app: KilitKelimeApp) {
        app.model.scope.launch {
            flow(app).first { it }
            var earned = false
            app.model.prefs.update { settings ->
                earned = LockFlower.earns(settings.lockFlower, hasWidget = true)
                settings.copy(lockFlower = true)
            }
            if (earned) Analytics.signal(Analytics.Signal.WIDGET_REWARD)
        }
    }
}
