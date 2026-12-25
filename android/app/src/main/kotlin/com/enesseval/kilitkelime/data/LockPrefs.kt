package com.enesseval.kilitkelime.data

import android.content.Context
import com.enesseval.kilitkelime.core.model.WidgetPrompt
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.floatPreferencesKey
import androidx.datastore.preferences.core.intPreferencesKey
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map

private val Context.store by preferencesDataStore("kelime")

/** Backgrounds for the lock-screen wallpaper word: six gradients/solids, or the user's photo. */
enum class WallpaperBackground(val raw: String, val title: String, val top: Long, val bottom: Long) {
    DUSK("dusk", "Alacakaranlık", 0xFF1B2942, 0xFF335AA6),
    PAPER("paper", "Kâğıt", 0xFFF4F1EB, 0xFFEAE6DE),
    INK("ink", "Mürekkep", 0xFF121110, 0xFF2A2825),
    EMBER("ember", "Kor", 0xFF442A08, 0xFFE49839),
    SAGE("sage", "Adaçayı", 0xFF1A3123, 0xFF50986B),
    MIST("mist", "Sis", 0xFFE2ECFD, 0xFFFBF9F5),
    PHOTO("photo", "Fotoğrafım", 0xFF000000, 0xFF000000);

    companion object {
        fun fromRaw(raw: String?) = entries.firstOrNull { it.raw == raw } ?: DUSK
    }
}

/** Device-only choices for the Android lock-screen surfaces. Learning settings live in the database. */
data class LockSettings(
    val wallpaperEnabled: Boolean = false,
    val background: WallpaperBackground = WallpaperBackground.DUSK,
    /** 0 = top, 0.5 = middle, 1 = bottom of the screen; the card's centre. */
    val position: Float = 0.72f,
    val notificationEnabled: Boolean = false,
    val onboardingLockAsked: Boolean = false,
    /** Cache key of the wallpaper last set ("slot|card|style|bg|pos"), so a slot is drawn once. */
    val lastWallpaperKey: String = "",
    val lastWeeklySummary: String = "",
    val lastReviewPrompt: Long = 0,
    /** Times the "Güzel bir tur oldu" reminder card was shown, and when last (epoch ms). */
    val reminderAskCount: Int = 0,
    val reminderAskLast: Long = 0,
    /** True once the app has opened the POST_NOTIFICATIONS system prompt (Android 13+). */
    val notificationsRequested: Boolean = false,
    /** Times the unprompted Pro offer (`PaywallTrigger.MOMENT`) opened, when last, and when any paywall last opened (epoch ms). */
    val paywallMomentCount: Int = 0,
    val paywallMomentLast: Long = 0,
    val paywallLast: Long = 0,
    /** 1.2 §5: the exam countdown as a dismissible ongoing notification. Off until the learner turns it on. */
    val examNotificationEnabled: Boolean = false,
    /** 1.4.4: the widget reminder's two days, its last × and "Ekledim" (ISO days, "" = none). */
    val widgetPromptFirst: String = "",
    val widgetPromptSecond: String = "",
    val widgetPromptDismissed: String = "",
    val widgetPromptAdded: Boolean = false,
    /** 1.4.4: the Kilit çiçeği is earned for good once a widget was seen; its sheet opens once. */
    val lockFlower: Boolean = false,
    val lockFlowerCelebrated: Boolean = false,
    /** 1.4.4: the "Kış teması" switch, and the last day the card's snow was swept (for its once-a-day signal). */
    /** Null until the user chooses; the offer card closed for good, and its "shown" signal sent. */
    val winterTheme: Boolean? = null,
    val winterOfferClosed: Boolean = false,
    val winterOfferShown: Boolean = false,
    val snowSweptDay: String = "",
)

private fun day(text: String) = text.takeIf { it.isNotEmpty() }?.let(java.time.LocalDate::parse)

fun LockSettings.widgetPromptState() =
    WidgetPrompt.State(day(widgetPromptFirst), day(widgetPromptSecond), day(widgetPromptDismissed), widgetPromptAdded)

fun LockSettings.withWidgetPrompt(state: WidgetPrompt.State) = copy(
    widgetPromptFirst = state.first?.toString().orEmpty(), widgetPromptSecond = state.second?.toString().orEmpty(),
)

class LockPrefs(private val context: Context) {
    private object K {
        val wallpaper = booleanPreferencesKey("wallpaper_enabled")
        val background = stringPreferencesKey("wallpaper_background")
        val position = floatPreferencesKey("wallpaper_position")
        val notification = booleanPreferencesKey("notification_enabled")
        val asked = booleanPreferencesKey("onboarding_lock_asked")
        val lastKey = stringPreferencesKey("wallpaper_last_key")
        val weekly = stringPreferencesKey("weekly_summary_seen")
        val reviewPrompt = longPreferencesKey("review_prompt_at")
        val askCount = intPreferencesKey("reminder_ask_count")
        val askLast = longPreferencesKey("reminder_ask_last")
        val requested = booleanPreferencesKey("notifications_requested")
        val momentCount = intPreferencesKey("paywall_moment_count")
        val momentLast = longPreferencesKey("paywall_moment_last")
        val paywallLast = longPreferencesKey("paywall_last")
        val examNotification = booleanPreferencesKey("exam_notification_enabled")
        val promptFirst = stringPreferencesKey("widget_prompt_first")
        val promptSecond = stringPreferencesKey("widget_prompt_second")
        val promptDismissed = stringPreferencesKey("widget_prompt_dismissed")
        val promptAdded = booleanPreferencesKey("widget_prompt_added")
        val lockFlower = booleanPreferencesKey("lock_flower")
        val lockFlowerCelebrated = booleanPreferencesKey("lock_flower_celebrated")
        val winterTheme = booleanPreferencesKey("winter_theme")
        val winterOfferClosed = booleanPreferencesKey("winter_offer_closed")
        val winterOfferShown = booleanPreferencesKey("winter_offer_shown")
        val snowSweptDay = stringPreferencesKey("snow_swept_day")
    }

    val flow: Flow<LockSettings> = context.store.data.map(::read)

    suspend fun current(): LockSettings = flow.first()

    private fun read(p: Preferences) = LockSettings(
        wallpaperEnabled = p[K.wallpaper] ?: false,
        background = WallpaperBackground.fromRaw(p[K.background]),
        position = p[K.position] ?: 0.72f,
        notificationEnabled = p[K.notification] ?: false,
        onboardingLockAsked = p[K.asked] ?: false,
        lastWallpaperKey = p[K.lastKey] ?: "",
        lastWeeklySummary = p[K.weekly] ?: "",
        lastReviewPrompt = p[K.reviewPrompt] ?: 0,
        reminderAskCount = p[K.askCount] ?: 0,
        reminderAskLast = p[K.askLast] ?: 0,
        notificationsRequested = p[K.requested] ?: false,
        paywallMomentCount = p[K.momentCount] ?: 0,
        paywallMomentLast = p[K.momentLast] ?: 0,
        paywallLast = p[K.paywallLast] ?: 0,
        examNotificationEnabled = p[K.examNotification] ?: false,
        widgetPromptFirst = p[K.promptFirst] ?: "",
        widgetPromptSecond = p[K.promptSecond] ?: "",
        widgetPromptDismissed = p[K.promptDismissed] ?: "",
        widgetPromptAdded = p[K.promptAdded] ?: false,
        lockFlower = p[K.lockFlower] ?: false,
        lockFlowerCelebrated = p[K.lockFlowerCelebrated] ?: false,
        winterTheme = p[K.winterTheme],
        winterOfferClosed = p[K.winterOfferClosed] ?: false,
        winterOfferShown = p[K.winterOfferShown] ?: false,
        snowSweptDay = p[K.snowSweptDay] ?: "",
    )

    suspend fun update(change: (LockSettings) -> LockSettings) {
        context.store.edit { p ->
            val next = change(read(p))
            p[K.wallpaper] = next.wallpaperEnabled
            p[K.background] = next.background.raw
            p[K.position] = next.position
            p[K.notification] = next.notificationEnabled
            p[K.asked] = next.onboardingLockAsked
            p[K.lastKey] = next.lastWallpaperKey
            p[K.weekly] = next.lastWeeklySummary
            p[K.reviewPrompt] = next.lastReviewPrompt
            p[K.askCount] = next.reminderAskCount
            p[K.askLast] = next.reminderAskLast
            p[K.requested] = next.notificationsRequested
            p[K.momentCount] = next.paywallMomentCount
            p[K.momentLast] = next.paywallMomentLast
            p[K.paywallLast] = next.paywallLast
            p[K.examNotification] = next.examNotificationEnabled
            p[K.promptFirst] = next.widgetPromptFirst
            p[K.promptSecond] = next.widgetPromptSecond
            p[K.promptDismissed] = next.widgetPromptDismissed
            p[K.promptAdded] = next.widgetPromptAdded
            p[K.lockFlower] = next.lockFlower
            p[K.lockFlowerCelebrated] = next.lockFlowerCelebrated
            next.winterTheme?.let { p[K.winterTheme] = it } ?: p.remove(K.winterTheme)
            p[K.winterOfferClosed] = next.winterOfferClosed
            p[K.winterOfferShown] = next.winterOfferShown
            p[K.snowSweptDay] = next.snowSweptDay
        }
    }
}
