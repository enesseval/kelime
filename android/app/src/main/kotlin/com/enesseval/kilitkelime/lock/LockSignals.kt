package com.enesseval.kilitkelime.lock

import android.content.Context
import com.enesseval.kilitkelime.KilitKelimeApp
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.analytics.WidgetUsage
import com.enesseval.kilitkelime.core.dates.LocalDates
import com.enesseval.kilitkelime.core.review.LockMetrics

/** The app side of [LockMetrics]: its own preferences file and TelemetryDeck. */
object LockSignals {
    @Volatile private var metrics: LockMetrics? = null

    /** One instance per process, so its synchronized methods really exclude each other. */
    fun of(context: Context): LockMetrics = metrics ?: synchronized(this) {
        metrics ?: create(context).also { metrics = it }
    }

    private fun create(context: Context): LockMetrics {
        val app = context.applicationContext as KilitKelimeApp
        val prefs = app.getSharedPreferences("lockmetrics", Context.MODE_PRIVATE)
        return LockMetrics(
            object : LockMetrics.Store {
                override fun get(key: String) = prefs.getString(key, null)
                override fun put(key: String, value: String) = prefs.edit().putString(key, value).apply()
            },
            { name, parameters -> Analytics.signal(name, parameters) },
            { LocalDates.of(app.model.clock.now, app.model.clock.zone).toString() },
        )
    }

    /** `lock.state`, called whenever the app comes to the front; goes out once a day. */
    suspend fun daily(app: KilitKelimeApp) {
        val settings = app.model.prefs.current()
        val state = LockMetrics.State(
            wallpaper = when {
                !app.lockScreen.wallpaperSupported() -> "unsupported"
                settings.wallpaperEnabled -> "on"
                else -> "off"
            },
            notification = settings.notificationEnabled && WordNotification.canPost(app),
            widget = WidgetUsage.installedFamily(app) != null,
        )
        // The key is only stored after a write that went through.
        of(app).state(state, writtenBefore = settings.lastWallpaperKey.isNotEmpty())
    }
}
