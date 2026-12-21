package com.enesseval.kilitkelime.notifications

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import androidx.work.workDataOf
import com.enesseval.kilitkelime.KilitKelimeApp
import com.enesseval.kilitkelime.MainActivity
import com.enesseval.kilitkelime.R
import com.enesseval.kilitkelime.core.dates.AppClock
import com.enesseval.kilitkelime.core.dates.dayIndex
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.games.Streak
import com.enesseval.kilitkelime.core.garden.Garden
import java.time.Duration
import java.time.LocalDateTime
import java.time.ZoneId
import java.util.concurrent.TimeUnit

object Channels {
    const val WORD = "word"
    const val REMINDER = "reminder"
    const val EXAM = "exam"
    const val CAMPAIGN = "campaign"

    fun create(context: Context) {
        val manager = context.getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(WORD, context.getString(R.string.channel_word), NotificationManager.IMPORTANCE_LOW).apply {
                description = context.getString(R.string.channel_word_description)
                setShowBadge(false)
                lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
            },
        )
        manager.createNotificationChannel(
            NotificationChannel(EXAM, context.getString(R.string.channel_exam), NotificationManager.IMPORTANCE_LOW).apply {
                description = context.getString(R.string.channel_exam_description)
                setShowBadge(false)
                lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
            },
        )
        manager.createNotificationChannel(
            NotificationChannel(CAMPAIGN, "Kampanya bildirimleri", NotificationManager.IMPORTANCE_DEFAULT).apply {
                description = "İndirim ve özel teklifler"
            },
        )
        manager.createNotificationChannel(
            NotificationChannel(REMINDER, context.getString(R.string.channel_reminder), NotificationManager.IMPORTANCE_DEFAULT).apply {
                description = context.getString(R.string.channel_reminder_description)
            },
        )
    }
}

/**
 * The daily reminder at the time chosen in onboarding or Ayarlar (port of `Reminder.swift`):
 * one notification a day, skipped when the learner already studied that day.
 */
object Reminder {
    private const val WORK = "reminder"

    fun schedule(context: Context, minutes: Int?) {
        val wm = WorkManager.getInstance(context)
        if (minutes == null) {
            wm.cancelUniqueWork(WORK)
            return
        }
        val now = LocalDateTime.ofInstant(AppClock.system.now, AppClock.system.zone)
        var at = now.toLocalDate().atTime(minutes / 60, minutes % 60)
        if (!at.isAfter(now)) at = at.plusDays(1)
        val delay = Duration.between(now.atZone(ZoneId.systemDefault()), at.atZone(ZoneId.systemDefault()))
        val request = OneTimeWorkRequestBuilder<ReminderWorker>().setInitialDelay(delay.toMillis(), TimeUnit.MILLISECONDS).build()
        wm.enqueueUniqueWork(WORK, ExistingWorkPolicy.REPLACE, request)
    }

    /** Debug "Geliştirici" only: today's reminder text in [seconds] seconds, studied today or not; sends no signal. */
    fun sendSoon(context: Context, seconds: Long) {
        com.enesseval.kilitkelime.dev.DevTools.stepReminder(context)
        val request = OneTimeWorkRequestBuilder<ReminderWorker>()
            .setInitialDelay(seconds, TimeUnit.SECONDS).setInputData(workDataOf(ReminderWorker.FORCE to true)).build()
        WorkManager.getInstance(context).enqueueUniqueWork("reminder-dev", ExistingWorkPolicy.REPLACE, request)
    }

    /** "20:30". */
    fun label(minutes: Int) = "%02d:%02d".format(minutes / 60, minutes % 60)
}

class ReminderWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        val app = applicationContext as KilitKelimeApp
        val (minutes, streak, thirsty) = app.model.read { db ->
            Triple(
                Settings.int(db, SettingKey.REMINDER_TIME), Streak.status(db, app.model.clock, app.model.isPro.value),
                Garden.thirstyCount(db, app.model.clock.today),
            )
        }
        val force = inputData.getBoolean(FORCE, false)
        if ((force || !streak.studiedToday) && NotificationManagerCompat.from(applicationContext).areNotificationsEnabled()) {
            // A streak at risk changes the text (docs/V1_1_PLAN.md §1).
            // Thirsty plants: one of four texts by the day it arrives; the dev button steps to the next on every press.
            val day = app.model.clock.today.dayIndex.toLong() + if (force) com.enesseval.kilitkelime.dev.DevTools.reminderSteps(applicationContext) else 0
            val thirstyText = Garden.reminder(thirsty, day)
            val title = thirstyText?.first ?: if (streak.atRisk) "Serin bu akşam bitiyor" else "Tekrar zamanı"
            val text = thirstyText?.second ?: if (streak.atRisk) "${streak.current} günlük serin bu akşam bitiyor. 2 dakikalık bir tur yeter."
            else "Günde bir hatırlatma: 2 dakikalık bir Hızlı Tekrar seni bekliyor."
            val open = PendingIntent.getActivity(
                applicationContext, 30,
                Intent(Intent.ACTION_VIEW, Uri.parse("kelime://review"), applicationContext, MainActivity::class.java),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            val notification = NotificationCompat.Builder(applicationContext, Channels.REMINDER)
                .setSmallIcon(R.drawable.ic_tile)
                .setContentTitle(title)
                .setContentText(text)
                .setStyle(NotificationCompat.BigTextStyle().bigText(text))
                .setContentIntent(open)
                .setAutoCancel(true)
                .build()
            runCatching { NotificationManagerCompat.from(applicationContext).notify(9, notification) }
        }
        if (!force) Reminder.schedule(applicationContext, minutes)
        return Result.success()
    }

    companion object {
        const val FORCE = "force"
    }
}
