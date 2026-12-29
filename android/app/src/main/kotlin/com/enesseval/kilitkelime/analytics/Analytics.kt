package com.enesseval.kilitkelime.analytics

import com.enesseval.kilitkelime.core.model.HeardFrom
import android.app.Application
import com.enesseval.kilitkelime.BuildConfig
import com.telemetrydeck.sdk.TelemetryDeck

/**
 * Anonymous usage signals through TelemetryDeck, the same app id and signal names as iOS
 * (`Usage.<event>`), plus the Android and 1.1 ones. No advertising id, no account id.
 */
object Analytics {
    private const val APP_ID = "E70DAA36-B891-49C0-9F68-3DBD35E8643C"

    enum class Event {
        onboardingDone, widgetInstalled, quickReview, puzzle, wordDetail, units, filter, sort,
        examCountdown, listCreated, listShared, listImported, paywallShown, purchase, placementTest, signedIn,
        // Android
        notificationOn, tileAdded,
    }

    /** 1.1 signals (docs/V1_1_PLAN.md §5), same names on iOS and Android. */
    object Signal {
        const val STREAK_DAY = "streak.day"
        const val STREAK_FREEZE_USED = "streak.freezeUsed"
        const val WEEKLY_OPENED = "weekly.opened"
        const val WEEKLY_SHARED = "weekly.shared"
        const val SHARE_CARD = "share.card"
        const val SHARE_PROMPT_SHOWN = "share.prompt.shown"
        const val SHARE_PROMPT_TAPPED = "share.prompt.tapped"
        const val SHARE_PROMPT_DISMISSED = "share.prompt.dismissed"
        const val SHARE_COMPLETED = "share.completed"
        const val INSTALL_REFERRER = "install.referrer"
        const val INVITE_OPENED = "invite.opened"
        const val INVITE_SHARED = "invite.shared"
        const val INVITE_CODE_COPIED = "invite.codeCopied"
        const val INVITE_CLAIM = "invite.claim"
        const val INVITE_REWARD_SEEN = "invite.rewardSeen"
        const val GOAL_SELECTED = "goal.selected"
        const val MISTAKES_OPENED = "mistakes.opened"
        const val YDSPLAN_SHOWN = "ydsplan.shown"
        const val YDSPLAN_PRO_TAPPED = "ydsplan.proTapped"
        const val EXAMQUIZ_FINISHED = "examquiz.finished"
        const val MISTAKES_ROUND = "mistakes.round.finished"
        const val WIDGET_PROMPT_SHOWN = "widget.prompt.shown"
        const val WIDGET_PROMPT_TAPPED = "widget.prompt.tapped"
        const val WIDGET_PROMPT_DISMISSED = "widget.prompt.dismissed"
        const val WIDGET_REWARD = "widget.reward"
        const val CAMPAIGN_SNOW_SWEPT = "campaign.snow.swept"
        const val WINTER_TOGGLE = "winter.toggle"
        const val WINTER_OFFER = "winter.offer"
        const val CAMPAIGN_BANNER_SHOWN = "campaign.banner.shown"
        const val CAMPAIGN_BANNER_TAPPED = "campaign.banner.tapped"
        const val CAMPAIGN_BANNER_DISMISSED = "campaign.banner.dismissed"
        const val CAMPAIGN_NOTIFICATION_SCHEDULED = "campaign.notification.scheduled"
        const val CAMPAIGN_NOTIFICATION_OPENED = "campaign.notification.opened"
        const val CAMPAIGN_NOTIFICATIONS_TOGGLE = "campaign.notifications.toggle"
        const val ONBOARDING_SOURCE = "onboarding.source"
        const val TILE_QUICK_REVIEW = "tile.quickReview"
        const val WALLPAPER_ENABLED = "wallpaper.enabled"
        const val REMINDER_ASK = "reminder.ask"
        const val PAYWALL_MOMENT = "paywall.moment"
        // 1.2 (docs/V1_2_PLAN.md §2)
        const val TRIAL_STARTED = "trial.started"
        const val TRIAL_ENDED = "trial.ended"
        // 1.3 (docs/SYNC.md, 2026-11-18)
        const val REVIEW_PROMPTED = "review.prompted"
        const val REVIEW_OPENED = "review.opened"
        // 1.4 (docs/V1_4_PLAN.md §1)
        const val ONBOARDING_STEP = "onboarding.step"
        const val PLACEMENT_STARTED = "placement.started"
        const val PLACEMENT_SKIPPED = "placement.skipped"
        const val PLAN_SELECTED = "paywall.planSelected"
        const val PURCHASE_STARTED = "paywall.purchaseStarted"
        const val PURCHASE_CANCELLED = "paywall.purchaseCancelled"
        const val PURCHASE_FAILED = "paywall.purchaseFailed"
        const val PAYWALL_DISMISSED = "paywall.dismissed"
        // 1.5 (docs/SYNC.md, 2026-12-29)
        const val PRICES_FAILED = "paywall.pricesFailed"
        const val REMINDER_PERMISSION = "reminder.permission"
        const val APP_CRASHED = "app.crashed"
        const val GARDEN_OPENED = "garden.opened"
        const val GARDEN_WATERED = "garden.watered"
        const val GARDEN_SHARED = "garden.shared"
        // 1.4 §10: the "Yenilikler" pages
        /** 1.5 (docs/V1_5_PLAN.md §6). No words or list names. */
        const val LANGUAGE_CHANGED = "language.changed"
        const val GERMAN_OPENED = "german.opened"
        const val GERMAN_ENABLED = "german.enabled"
        const val GERMAN_DISABLED = "german.disabled"
        const val GERMAN_LIMIT_CARD = "german.limitCard"
        const val WHATSNEW_SHOWN = "whatsnew.shown"
        const val WHATSNEW_CLOSED = "whatsnew.closed"
    }

    fun start(app: Application) {
        val builder = TelemetryDeck.Builder().appID(APP_ID).showDebugLogs(false)
        if (BuildConfig.DEBUG) builder.testMode(true)
        TelemetryDeck.start(app, builder)
    }

    /** "Nereden duydun?" ([HeardFrom.tag] puts it on the signals split by source). */
    @Volatile var heardFrom: String? = null

    fun send(event: Event, parameters: Map<String, String> = emptyMap()) {
        signal("Usage.${event.name}", parameters)
    }

    /** `Usage.notificationOn`, once per install: from the toggle or from a fresh permission grant. */
    fun notificationOn(context: android.content.Context) {
        val prefs = context.getSharedPreferences("usage", android.content.Context.MODE_PRIVATE)
        if (prefs.getBoolean("usage.notificationOn", false)) return
        prefs.edit().putBoolean("usage.notificationOn", true).apply()
        send(Event.notificationOn)
    }

    fun signal(name: String, parameters: Map<String, String> = emptyMap()) {
        runCatching { TelemetryDeck.signal(name, HeardFrom.tag(name, parameters, heardFrom)) }
    }
}

/**
 * `Usage.widgetInstalled`, once per install, when a Kilit Kelime home-screen widget is first seen
 * (iOS sends it from Bugün once WidgetCenter reports a widget; key `usage.widgetSeen`). Checked at
 * launch and when a widget provider gets its first instance (onEnabled).
 */
object WidgetUsage {
    private const val KEY = "usage.widgetSeen"

    fun check(context: android.content.Context) {
        val prefs = context.getSharedPreferences("usage", android.content.Context.MODE_PRIVATE)
        if (prefs.getBoolean(KEY, false)) return
        val family = installedFamily(context) ?: return
        prefs.edit().putBoolean(KEY, true).apply()
        Analytics.send(Analytics.Event.widgetInstalled, mapOf("family" to family))
    }

    /** The family of a widget now on the home screen, or null when there is none. */
    fun installedFamily(context: android.content.Context): String? {
        val manager = android.appwidget.AppWidgetManager.getInstance(context)
        return listOf(
            "card" to com.enesseval.kilitkelime.widget.CardWidgetReceiver::class.java,
            "quiz" to com.enesseval.kilitkelime.widget.QuizWidgetReceiver::class.java,
            "large" to com.enesseval.kilitkelime.widget.LargeWidgetReceiver::class.java,
        ).firstOrNull { (_, receiver) ->
            runCatching { manager.getAppWidgetIds(android.content.ComponentName(context, receiver)).isNotEmpty() }.getOrDefault(false)
        }?.first
    }
}

