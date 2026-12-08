package com.enesseval.kilitkelime.analytics

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.enesseval.kilitkelime.BuildConfig
import java.time.LocalDate

/**
 * `app.crashed` (docs/V1_4_PLAN.md §1): the uncaught-exception handler only writes the facts down; the
 * next launch sends them. Class names, a code line and the screen's route name: no message, no words.
 */
object CrashLog {
    private const val PREFS = "crash"
    private const val OURS = "com.enesseval.kilitkelime"

    /** The last open screen, a route name without arguments. */
    @Volatile var screen: String = "launch"

    fun install(context: Context) {
        val previous = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { thread, error ->
            runCatching {
                val chain = generateSequence(error) { it.cause }.take(8).toList()
                val frame = chain.asReversed().firstNotNullOfOrNull { e -> e.stackTrace.firstOrNull { it.className.startsWith(OURS) } }
                context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                    .putString("version", BuildConfig.VERSION_NAME)
                    .putString("build", BuildConfig.VERSION_CODE.toString())
                    .putString("exception", chain.last().javaClass.name)
                    .putString("frame", frame?.let { "${it.className.removePrefix("$OURS.")}.${it.methodName}:${it.lineNumber}" } ?: "-")
                    .putString("screen", screen)
                    .commit() // the process is about to die
            }
            previous?.uncaughtException(thread, error)
        }
    }

    fun sendPending(context: Context) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (!prefs.contains("exception")) return
        Analytics.signal(
            Analytics.Signal.APP_CRASHED,
            listOf("version", "build", "exception", "frame", "screen").associateWith { prefs.getString(it, null) ?: "-" },
        )
        prefs.edit().clear().apply()
    }
}

/** `reminder.permission`, at most once a day, on the day's first open. */
object PermissionSignal {
    private const val KEY = "usage.permissionDay"

    fun daily(context: Context, requested: Boolean) {
        val prefs = context.getSharedPreferences("usage", Context.MODE_PRIVATE)
        val today = LocalDate.now().toString()
        if (prefs.getString(KEY, null) == today) return
        prefs.edit().putString(KEY, today).apply()
        Analytics.signal(Analytics.Signal.REMINDER_PERMISSION, mapOf("state" to state(context, requested)))
    }

    private fun state(context: Context, requested: Boolean): String {
        if (Build.VERSION.SDK_INT >= 33) {
            val granted = ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
            if (!granted) return if (requested) "denied" else "notAsked"
        }
        return if (NotificationManagerCompat.from(context).areNotificationsEnabled()) "granted" else "denied"
    }
}
