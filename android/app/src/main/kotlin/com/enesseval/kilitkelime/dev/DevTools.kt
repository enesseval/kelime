package com.enesseval.kilitkelime.dev

import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.platform.LocalContext
import androidx.core.app.NotificationManagerCompat
import com.enesseval.kilitkelime.BuildConfig
import com.enesseval.kilitkelime.core.dates.AppClock
import com.enesseval.kilitkelime.core.model.FreeTrial
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.notifications.Reminder
import com.enesseval.kilitkelime.notifications.ReminderAskSheet
import com.enesseval.kilitkelime.ui.LocalApp
import com.enesseval.kilitkelime.ui.LocalRouter
import com.enesseval.kilitkelime.ui.components.Divider
import com.enesseval.kilitkelime.ui.components.SettingsRow
import com.enesseval.kilitkelime.ui.components.SettingsSection
import kotlinx.coroutines.launch

/**
 * Debug builds only (docs/V1_4_PLAN.md §8): move the app's own clock forward, end the trial, look at
 * screens, send the reminder. Every date rule reads [AppClock.system], so the offset moves them all.
 * Nothing here sends a signal. The release build never calls any of it.
 */
object DevTools {
    private const val FILE = "dev_tools"
    private const val OFFSET = "offset_days"
    private const val STEPS = "reminder_steps"

    /** At launch, before anything reads the clock. */
    fun restore(context: Context) {
        if (!BuildConfig.DEBUG) return
        AppClock.debugOffsetDays = context.getSharedPreferences(FILE, Context.MODE_PRIVATE).getLong(OFFSET, 0)
    }

    /** Each press of "Bildirimi 5 sn sonra gönder" shows the next of the four thirsty-plant texts. */
    fun stepReminder(context: Context) {
        if (!BuildConfig.DEBUG) return
        val prefs = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)
        prefs.edit().putLong(STEPS, prefs.getLong(STEPS, 0) + 1).apply()
    }

    fun reminderSteps(context: Context): Long =
        if (BuildConfig.DEBUG) context.getSharedPreferences(FILE, Context.MODE_PRIVATE).getLong(STEPS, 0) else 0

    fun setOffset(context: Context, days: Long) {
        if (!BuildConfig.DEBUG) return
        AppClock.debugOffsetDays = days
        context.getSharedPreferences(FILE, Context.MODE_PRIVATE).edit().putLong(OFFSET, days).apply()
    }
}

@Composable
fun DevSection() {
    if (!BuildConfig.DEBUG) return
    val app = LocalApp.current
    val router = LocalRouter.current
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var days by remember { mutableLongStateOf(AppClock.debugOffsetDays) }
    var askPreview by remember { mutableStateOf(false) }

    fun shift(to: Long) {
        DevTools.setOffset(context, to)
        days = to
        scope.launch {
            // Back to the real day: the "latest time seen" of the trial would otherwise stay in the future.
            if (to == 0L) app.model.write("dev-clock") { db -> Settings.set(db, SettingKey.TRIAL_SEEN, System.currentTimeMillis().toString()) }
            app.model.writeAndRequeue("dev-clock") {}
            Reminder.schedule(context, app.model.read { db -> Settings.int(db, SettingKey.REMINDER_TIME) })
            router.toast = "Uygulama günü: ${if (to > 0) "+$to" else "0"}. Etkisi uygulama yeniden ön plana gelince tam görünür."
        }
    }

    fun preview(trigger: PaywallTrigger) {
        app.model.devPreview = true
        router.showPaywall(trigger)
    }

    SettingsSection("GELİŞTİRİCİ (yalnızca debug)") {
        SettingsRow("Uygulama günü: +$days", "Tüm tarih hesapları bu saatten okunur")
        Divider()
        SettingsRow("+1 gün", onClick = { shift(days + 1) })
        Divider()
        SettingsRow("+3 gün", onClick = { shift(days + 3) })
        Divider()
        SettingsRow("Sıfırla", onClick = { shift(0) })
        Divider()
        SettingsRow("Denemeyi şimdi bitir", "Bir sonraki ön plana gelişte bitiş ekranı kurallara göre çıkar", onClick = {
            scope.launch {
                val now = AppClock.system.now.toEpochMilli()
                app.model.write("dev-trial") { db ->
                    Settings.set(db, SettingKey.TRIAL_START, (now - FreeTrial.DURATION_MS - 1000).toString())
                    Settings.set(db, SettingKey.TRIAL_SEEN, now.toString())
                }
                router.toast = "Deneme bitti sayıldı. Uygulamayı arka plana alıp geri aç."
            }
        })
        Divider()
        SettingsRow("Yeni kullanıcı gibi davran (günde 2 oyun)", "Bugünkü oyun sayacı sıfırlanır", onClick = {
            scope.launch { app.model.write("dev-games") { db -> com.enesseval.kilitkelime.core.games.FreeGameLimit.force(db, true) }; router.toast = "Oyun sınırı açık" }
        })
        Divider()
        SettingsRow("Eski kullanıcı gibi davran (sınırsız oyun)", onClick = {
            scope.launch { app.model.write("dev-games") { db -> com.enesseval.kilitkelime.core.games.FreeGameLimit.force(db, false) }; router.toast = "Oyun sınırı kapalı" }
        })
        Divider()
        SettingsRow("3. gün teklifi", onClick = { preview(PaywallTrigger.DAY3) })
        Divider()
        SettingsRow("Ödeme ekranı", onClick = { preview(PaywallTrigger.BASE) })
        Divider()
        SettingsRow("Ödeme ekranı (Bahçe temaları)", onClick = { preview(PaywallTrigger.GARDEN) })
        Divider()
        SettingsRow("Kampanya: indirimli (499,99)", "Önizleme; satın alınamaz", onClick = { CampaignPreview.show(app, "499,99 TL", 499_990_000) })
        SettingsRow("Kampanya: indirimsiz (699,99)", "Önizleme; satın alınamaz", onClick = { CampaignPreview.show(app, "699,99 TL", 699_990_000) })
        SettingsRow("Kampanya bildirimini gönder", "Önce bir kampanya önizlemesi aç", onClick = { CampaignPreview.notify(app) })
        // The debug package has no store products: the sheet is looked at with the Turkish price written in.
        SettingsRow("YDS planı sayfası", "Önizleme; satın alınamaz", onClick = { router.selectTab(com.enesseval.kilitkelime.ui.Tab.TODAY); router.planSource = "preview" })
        Divider()
        SettingsRow("Yenilikler (1.4.0)", "Kayıt yazmaz, sinyal göndermez", onClick = { router.openWhatsNew(preview = true) })
        SettingsRow("Yeni dil sayfası (1.5)", "Kayıt yazmaz, sinyal göndermez", onClick = { router.openLanguagesWelcome(preview = true) })
        Divider()
        SettingsRow("Bildirim sorusu", onClick = { askPreview = true })
        Divider()
        SettingsRow("Bildirimi 5 sn sonra gönder", "Günlük bildirimin o anki metni", onClick = {
            if (NotificationManagerCompat.from(context).areNotificationsEnabled()) {
                Reminder.sendSoon(context, 5)
                router.toast = "5 sn sonra gelecek"
            } else router.toast = "Bildirimler kapalı (telefon ayarları)"
        })
        Divider()
        SettingsRow("Bildirim sorusunu sıfırla", "Sayaç ve gösterildi bilgisi silinir; sistem izni değişmez", onClick = {
            scope.launch {
                app.model.prefs.update { it.copy(reminderAskCount = 0, reminderAskLast = 0) }
                router.toast = "Bildirim sorusu sıfırlandı"
            }
        })
    }
    if (askPreview) ReminderAskSheet(preview = true) { askPreview = false }
}
