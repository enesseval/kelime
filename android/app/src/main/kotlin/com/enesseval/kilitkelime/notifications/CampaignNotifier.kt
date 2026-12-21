package com.enesseval.kilitkelime.notifications

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import androidx.work.workDataOf
import com.enesseval.kilitkelime.BuildConfig
import com.enesseval.kilitkelime.KilitKelimeApp
import com.enesseval.kilitkelime.MainActivity
import com.enesseval.kilitkelime.R
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.model.Campaign
import com.enesseval.kilitkelime.core.model.ProEntitlement
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.store.campaignPrice
import com.revenuecat.purchases.PackageType
import com.revenuecat.purchases.Purchases
import com.revenuecat.purchases.awaitCustomerInfo
import com.revenuecat.purchases.awaitOfferings
import com.revenuecat.purchases.models.Price
import java.time.Duration
import java.time.LocalDateTime
import java.util.concurrent.TimeUnit

/**
 * The campaign's two local notifications (docs/V1_4_3_PLAN.md §7.5; the times are [Campaign.notifications]).
 * A worker looks twice a day, whether or not the app is opened, and nothing is posted unless the offering
 * can be read at that moment.
 */
object CampaignNotifier {
    private const val PERIODIC = "campaign"
    private const val NOW = "campaign-now"
    private const val LATER = "campaign-later"
    private const val PREFS = "kelime_campaign"
    private const val ID_START = 40
    private const val ID_LAST = 41

    /** Debug builds only (dev/CampaignPreview.kt): a campaign without the store, sent as if it were noon. */
    var preview: Pair<Campaign, Price>? = null

    private val online = Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build()

    fun start(context: Context) {
        val request = PeriodicWorkRequestBuilder<CampaignWorker>(12, TimeUnit.HOURS).setConstraints(online).build()
        WorkManager.getInstance(context).enqueueUniquePeriodicWork(PERIODIC, ExistingPeriodicWorkPolicy.KEEP, request)
        tickSoon(context)
    }

    fun tickSoon(context: Context) = schedule(context, NOW, Duration.ZERO)

    /** Switched off or lifetime bought: nothing waiting stays. */
    fun cancel(context: Context) {
        WorkManager.getInstance(context).cancelUniqueWork(LATER)
        NotificationManagerCompat.from(context).apply { cancel(ID_START); cancel(ID_LAST) }
    }

    /** Two names, so a run booking the later look never cancels itself. */
    private fun schedule(context: Context, name: String, delay: Duration) {
        val request = OneTimeWorkRequestBuilder<CampaignWorker>()
            .setInitialDelay(delay.toMillis(), TimeUnit.MILLISECONDS).setConstraints(online)
            .setInputData(workDataOf(CampaignWorker.LATER to (name == LATER))).build()
        WorkManager.getInstance(context).enqueueUniqueWork(name, ExistingWorkPolicy.REPLACE, request)
    }

    /** Reads the campaign and the person, posts what is due and books the next look (not from [later] runs). */
    suspend fun tick(app: KilitKelimeApp, later: Boolean) {
        val (enabled, owner) = app.model.read { db ->
            (Settings.string(db, SettingKey.CAMPAIGN_NOTIFICATIONS) != "0") to Settings.bool(db, SettingKey.LIFETIME_OWNER)
        }
        if (!enabled || owner || !NotificationManagerCompat.from(app).areNotificationsEnabled()) return
        val fake = preview.takeIf { BuildConfig.DEBUG }
        val (campaign, price) = fake ?: run {
            if (!app.purchases.configure()) return
            val offering = runCatching { Purchases.sharedInstance.awaitOfferings().current }.getOrNull() ?: return
            val campaign = Campaign.parse(offering.metadata, app.model.clock.now)
            if (campaign == null) {
                cancel(app)
                return
            }
            val price = offering.availablePackages.firstOrNull { it.packageType == PackageType.LIFETIME }?.product?.price ?: return
            // A lifetime bought elsewhere (iOS, another device).
            val info = runCatching { Purchases.sharedInstance.awaitCustomerInfo() }.getOrNull() ?: return
            val entitlement = info.entitlements[ProEntitlement.ENTITLEMENT]
            if (entitlement?.isActive == true && entitlement.expirationDate == null) return
            campaign to price
        }

        val prefs = app.getSharedPreferences(if (fake == null) PREFS else "${PREFS}_preview", Context.MODE_PRIVATE)
        if (fake != null) prefs.edit().clear().apply()
        val clock = LocalDateTime.ofInstant(app.model.clock.now, app.model.clock.zone)
        val now = if (fake == null) clock else clock.toLocalDate().atTime(12, 0)
        val plan = campaign.notifications(now, prefs.getBoolean(done(Campaign.Kind.START), false), prefs.getBoolean(done(Campaign.Kind.LAST_DAY), false))
        if (plan.skipStart) prefs.edit().putBoolean(done(Campaign.Kind.START), true).apply()
        plan.send?.let { kind ->
            planned(app, kind)
            prefs.edit().putBoolean(done(kind), true).apply()
            post(app, campaign, kind, campaignPrice(price), campaign.was(price.amountMicros, price.currencyCode))
        }
        val next = plan.next ?: return
        planned(app, if (next.toLocalDate() == campaign.endDay.minusDays(1)) Campaign.Kind.LAST_DAY else Campaign.Kind.START)
        // A run that was itself booked leaves the booking to the periodic look.
        if (!later) schedule(app, LATER, Duration.between(now, next))
    }

    /** `campaign.notification.scheduled`, once per kind. */
    private fun planned(app: KilitKelimeApp, kind: Campaign.Kind) {
        val prefs = app.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val key = "planned.${kind.raw}"
        if (prefs.getBoolean(key, false)) return
        prefs.edit().putBoolean(key, true).apply()
        Analytics.signal(Analytics.Signal.CAMPAIGN_NOTIFICATION_SCHEDULED, mapOf("kind" to kind.raw))
    }

    private fun done(kind: Campaign.Kind) = "done.${kind.raw}"

    private fun post(context: Context, campaign: Campaign, kind: Campaign.Kind, price: String, was: String?) {
        val id = if (kind == Campaign.Kind.START) ID_START else ID_LAST
        val open = PendingIntent.getActivity(
            context, id, Intent(Intent.ACTION_VIEW, Uri.parse("kelime://paywall?kind=${kind.raw}"), context, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val text = campaign.body(kind, price, was)
        val notification = NotificationCompat.Builder(context, Channels.CAMPAIGN)
            .setSmallIcon(R.drawable.ic_tile)
            .setContentTitle(campaign.title(kind))
            .setContentText(text)
            .setStyle(NotificationCompat.BigTextStyle().bigText(text))
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        runCatching { NotificationManagerCompat.from(context).notify(id, notification) }
    }
}

class CampaignWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        CampaignNotifier.tick(applicationContext as KilitKelimeApp, inputData.getBoolean(LATER, false))
        return Result.success()
    }

    companion object {
        const val LATER = "later"
    }
}
