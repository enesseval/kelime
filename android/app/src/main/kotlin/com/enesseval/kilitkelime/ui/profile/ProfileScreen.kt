package com.enesseval.kilitkelime.ui.profile

import com.enesseval.kilitkelime.core.learning.Extra
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.model.Language
import com.enesseval.kilitkelime.ui.language.setLanguage
import com.enesseval.kilitkelime.ui.language.KeepEnglishDialog
import androidx.compose.ui.graphics.Color
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Switch
import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.ui.components.LocalSnow
import com.enesseval.kilitkelime.ui.components.snowCard
import com.enesseval.kilitkelime.core.model.WinterTheme
import com.enesseval.kilitkelime.notifications.CampaignNotifier
import com.enesseval.kilitkelime.core.model.Goal
import com.enesseval.kilitkelime.ui.components.GoalChips
import androidx.compose.material.icons.outlined.CardGiftcard
import android.Manifest
import android.app.TimePickerDialog
import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.draw.clip
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Verified
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material3.Icon
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.BuildConfig
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.content.Curriculum
import com.enesseval.kilitkelime.core.learning.ProgressReset
import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.ExamCountdown
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import com.enesseval.kilitkelime.core.model.Preferences
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.model.WidgetContent
import com.enesseval.kilitkelime.core.model.WidgetMode
import com.enesseval.kilitkelime.notifications.Reminder
import com.enesseval.kilitkelime.ui.AVATARS
import com.enesseval.kilitkelime.ui.Avatar
import com.enesseval.kilitkelime.ui.LocalActivity
import com.enesseval.kilitkelime.ui.LocalApp
import com.enesseval.kilitkelime.ui.LocalRouter
import com.enesseval.kilitkelime.ui.components.Divider
import com.enesseval.kilitkelime.ui.components.Gap
import com.enesseval.kilitkelime.ui.components.PrimaryButton
import com.enesseval.kilitkelime.ui.components.ScreenTitle
import com.enesseval.kilitkelime.ui.components.SettingsRow
import com.enesseval.kilitkelime.ui.components.SettingsSection
import com.enesseval.kilitkelime.ui.components.SettingsToggle
import com.enesseval.kilitkelime.ui.components.SurfaceCard
import com.enesseval.kilitkelime.ui.components.TintedButton
import com.enesseval.kilitkelime.ui.components.TurkishDate
import com.enesseval.kilitkelime.ui.loadData
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette
import com.enesseval.kilitkelime.ui.words.SearchFieldPlain
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.relocation.BringIntoViewRequester
import androidx.compose.foundation.relocation.bringIntoViewRequester
import androidx.compose.runtime.LaunchedEffect
import android.app.DatePickerDialog
import androidx.compose.runtime.DisposableEffect
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.material.icons.outlined.CreditCard
import androidx.compose.material.icons.outlined.ChatBubbleOutline
import androidx.compose.material.icons.outlined.PanTool
import androidx.compose.material.icons.outlined.Description
import androidx.compose.material.icons.outlined.Refresh
import androidx.compose.material.icons.outlined.StarBorder
import androidx.compose.material.icons.outlined.IosShare
import androidx.compose.foundation.layout.wrapContentHeight
import androidx.compose.foundation.layout.heightIn
import com.enesseval.kilitkelime.notifications.ReminderAsk
import com.enesseval.kilitkelime.ui.word.Speaker
import kotlinx.coroutines.launch
import java.time.LocalDate

const val TERMS_URL = "https://enesseval.github.io/kelime/kosullar.html"
const val PRIVACY_URL = "https://enesseval.github.io/kelime/gizlilik.html"

private data class SettingsData(
    val prefs: Preferences,
    val levels: List<CEFRLevel>,
    val goal: Goal.Selected?,
    val reminder: Int?,
    val speechRate: Float,
    val shareSuggestions: Boolean,
    val campaignNotifications: Boolean,
    /** The languages this build has words for, and the open ones. */
    val offered: List<Language>,
    val open: List<Language>,
) {
    val english: Boolean get() = open.any { it.code == Languages.EN }
}

@OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class, ExperimentalFoundationApi::class)
@Composable
fun ProfileScreen() {
    val app = LocalApp.current
    val router = LocalRouter.current
    val activity = LocalActivity.current
    val context = LocalContext.current
    val c = Palette.current
    val scope = rememberCoroutineScope()
    val pro by app.model.purchased.collectAsState()
    val proNow by app.model.isPro.collectAsState()
    val setExamCountdown = rememberExamCountdownSetter()
    val planNow by app.model.ydsPlan.collectAsState()
    val trial by app.model.trial.collectAsState()
    val account by app.account.state.collectAsState()
    val lock by app.model.prefs.flow.collectAsState(initial = null)
    val data by loadData { db ->
        SettingsData(
            Preferences.load(db), Curriculum.levels(db), Goal.current(db, app.model.clock.today), Settings.int(db, SettingKey.REMINDER_TIME),
            Settings.string(db, SettingKey.SPEECH_RATE)?.toFloatOrNull() ?: 0.9f,
            com.enesseval.kilitkelime.core.review.ShareProgress.enabled(db), Settings.string(db, SettingKey.CAMPAIGN_NOTIFICATIONS) != "0",
            Learning.available(db), Learning.open(db),
        )
    }
    var picker by remember { mutableStateOf<String?>(null) }
    var enteringCode by remember { mutableStateOf(false) }
    var asking by remember { mutableStateOf<Language?>(null) }
    asking?.let { language ->
        KeepEnglishDialog(language, onDismiss = { asking = null }) { only -> asking = null; setLanguage(app, language.code, true, only) }
    }
    // Read again when the sheet closes: a used code hides the row.
    val canEnterCode = remember(enteringCode) { app.invites.canEnter() }
    if (enteringCode) InviteCodeSheet { enteringCode = false }
    var confirm by remember { mutableStateOf<String?>(null) }
    var editing by remember { mutableStateOf(false) }
    val speaker = remember { Speaker(context) }
    DisposableEffect(Unit) { onDispose { speaker.shutdown() } }
    var pendingReminder by remember { mutableStateOf<Int?>(null) }

    // Kelimelerim's "Başka dil ekle" comes here.
    val languagesSection = remember { BringIntoViewRequester() }
    LaunchedEffect(router.languagesRequested, data != null) {
        if (!router.languagesRequested || data == null) return@LaunchedEffect
        kotlinx.coroutines.delay(200)
        languagesSection.bringIntoView()
        router.languagesRequested = false
    }

    fun open(url: String) = context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))

    suspend fun setReminder(minutes: Int) {
        app.model.write("reminder") { db -> Settings.setInt(db, SettingKey.REMINDER_TIME, minutes) }
        Reminder.schedule(context, minutes)
    }

    val notifications = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        val minutes = pendingReminder
        pendingReminder = null
        if (granted && minutes != null) scope.launch { setReminder(minutes) }
        else if (!granted) router.toast = "Bildirim izni Ayarlar'dan açılabilir"
    }

    Column(
        Modifier.fillMaxSize().statusBarsPadding().verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp).padding(top = 6.dp, bottom = 32.dp),
        verticalArrangement = Arrangement.spacedBy(18.dp),
    ) {
        ScreenTitle("Profil")
        val d = data ?: return@Column

        // Same sections and order as iOS SettingsView: Hesap, Pro, Seviye ve sınav, Widget,
        // Hatırlatma ve telaffuz, Baştan başla, Uygulama, about. No developer section on Android (the owner removed it).
        SettingsSection("HESAP") {
            val profile = account.profile
            if (account.isSignedIn && profile != null) {
                Row(
                    Modifier.fillMaxWidth().clickable { editing = true }.padding(16.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(14.dp),
                ) {
                    Avatar(profile.avatar, profile.name, 52)
                    Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                        Text(profile.name, style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink)
                        Text(
                            profile.username?.let { "@$it" } ?: "Kullanıcı adı seç",
                            style = KelimeType.ui(13.sp), color = if (profile.username == null) c.accent else c.ink2,
                        )
                    }
                    Text("Düzenle ›", style = KelimeType.ui(14.sp), color = c.ink2)
                }
                Divider()
                SettingsRow("Listelerim") {
                    Text(
                        when {
                            account.syncing -> "Eşitleniyor…"
                            account.error != null -> "Tekrar dene"
                            account.lastSync != null -> "Eşitlendi · " + TurkishDate.header(LocalDate.now())
                            else -> "Eşitle"
                        },
                        style = KelimeType.ui(14.sp), color = if (account.error == null) c.ink2 else c.amberInk,
                        modifier = Modifier.clickable(enabled = !account.syncing) { scope.launch { app.account.sync() } }.padding(vertical = 8.dp),
                    )
                }
                Divider()
                RowText("Çıkış yap", c.ink) { confirm = "signout" }
                Divider()
                RowText("Hesabı sil", c.amberInk) { confirm = "delete" }
            } else if (account.isSignedIn) {
                SettingsRow("Hesap yükleniyor")
            } else {
                Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    Text("Hesabını bağla", style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink)
                    Text(
                        // Lists and Keşfet are English: not named while English is off.
                        if (!d.english) "Pro üyeliğin hesabına bağlanır; cihazlarında da açılır."
                        else "Listelerin yedeklenir ve cihazlarında eşitlenir. Listelerini linkle paylaşabilir ya da Keşfet'te herkese açabilirsin. Pro üyeliğin de hesabına bağlanır.",
                        style = KelimeType.ui(13.sp), color = c.ink2,
                    )
                    PrimaryButton("Google ile devam et", height = 48.dp) { scope.launch { app.account.signInWithGoogle(activity) } }
                    account.error?.let { Text(it, style = KelimeType.ui(12.sp), color = c.amberInk) }
                }
            }
        }

        // Pro: an entry that is always there (store review must find the purchases), or the membership.
        if (!pro && planNow) {
            SettingsSection("ÜYELİK") { SettingsRow(com.enesseval.kilitkelime.core.model.YDSPlan.PROFILE_ROW) }
        }
        if (pro) {
            SettingsSection("ÜYELİK") {
                if (planNow) {
                    SettingsRow(com.enesseval.kilitkelime.core.model.YDSPlan.PROFILE_ROW)
                    Divider()
                }
                SettingsRow("Kilit Kelime Pro") {
                    Icon(Icons.Filled.Verified, null, tint = c.greenInk, modifier = Modifier.size(18.dp))
                    Text(" Pro", style = KelimeType.ui(15.sp, FontWeight.SemiBold), color = c.greenInk)
                }
                Divider()
                LinkRow("Aboneliği yönet", Icons.Outlined.CreditCard) { open("https://play.google.com/store/account/subscriptions") }
            }
        } else {
            Row(
                Modifier.snowCard(16.dp).fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(c.accentSoft)
                    .clickable { router.showPaywall(PaywallTrigger.BASE) }.padding(16.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(14.dp),
            ) {
                Box(Modifier.size(44.dp).clip(RoundedCornerShape(12.dp)).background(c.accent), contentAlignment = Alignment.Center) {
                    Text("✦", style = KelimeType.ui(20.sp, FontWeight.SemiBold), color = c.onAccent)
                }
                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                    Text("Kilit Kelime Pro", style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink)
                    Text(
                        if (trial.active) "Deneme: ${trial.daysLeft} gün kaldı"
                        else com.enesseval.kilitkelime.core.model.PaywallText.profileLine(d.open),
                        style = KelimeType.ui(13.sp, if (trial.active) FontWeight.SemiBold else FontWeight.Normal), color = if (trial.active) c.accent else c.ink2,
                    )
                }
                Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, null, tint = c.ink2.copy(alpha = 0.6f))
            }
        }

        if (d.offered.size > 1) Box(Modifier.bringIntoViewRequester(languagesSection)) {
        SettingsSection("ÖĞRENDİĞİM DİLLER") {
            d.offered.forEachIndexed { index, language ->
                if (index > 0) Divider()
                val on = d.open.any { it.code == language.code }
                SettingsRow(language.name) {
                    Switch(
                        on,
                        { wanted ->
                            if (!wanted || language.code == Languages.EN) setLanguage(app, language.code, wanted)
                            else scope.launch {
                                if (app.model.read { db -> Extra.shouldAsk(db, language.code) }) asking = language
                                else setLanguage(app, language.code, true)
                            }
                        },
                        // The last open language stays.
                        enabled = !on || d.open.size > 1,
                        colors = SwitchDefaults.colors(checkedTrackColor = c.green, checkedThumbColor = Color.White, uncheckedTrackColor = c.surface2, uncheckedBorderColor = c.line),
                    )
                }
            }
        }
        }

        // Level and exams belong to English.
        if (d.english) SettingsSection("SEVİYE VE SINAV") {
            SettingsRow("Seviye", d.prefs.level.raw, onClick = { picker = "level" })
            Divider()
            SettingsRow("Hedef", Goal.label(d.goal?.exam), onClick = { picker = "goal" })
            d.goal?.let { (exam, date) ->
                Divider()
                SettingsRow("Sınav", exam.raw, onClick = { picker = "exam" })
                if (date != null) {
                    Divider()
                    SettingsToggle(
                        "Kilit ekranında geri sayım", lock?.examNotificationEnabled == true && (proNow || (planNow && exam == DeckID.YDS)),
                        detail = "Kapatılabilir bildirim: sınava kaç gün kaldığı ve bugünkü hedef. Sınav günü geçince kendiliğinden kapanır." + if (proNow || (planNow && exam == DeckID.YDS)) "" else " Pro özelliği.",
                    ) { on -> setExamCountdown(on) }
                }
                Divider()
                SettingsRow("Sınav tarihi", date?.let(TurkishDate::long) ?: "Tarih seç", onClick = {
                    val from = date ?: app.model.clock.today.plusMonths(2)
                    DatePickerDialog(context, { _, y, m, day ->
                        scope.launch { app.model.write("exam") { db -> Goal.save(exam, LocalDate.of(y, m + 1, day), db) } }
                    }, from.year, from.monthValue - 1, from.dayOfMonth).apply { datePicker.minDate = System.currentTimeMillis() }.show()
                })
            }
        }

        // iOS: Değişim sıklığı, Kilit ekranı görünümü, Gösterilecekler, Widget nasıl eklenir?
        // Android adds the lock-screen word (wallpaper / notification), its widget equivalent.
        SettingsSection("WIDGET") {
            SettingsRow("Değişim sıklığı", rotationTitle(d.prefs.effectiveRotation), onClick = router::openRotation)
            Divider()
            SettingsRow("Kilit ekranı görünümü", d.prefs.defaultWidgetMode.label, onClick = { picker = "mode" })
            Divider()
            SettingsRow("Gösterilecekler", d.prefs.widgetContent.label, onClick = { picker = "content" })
            Divider()
            SettingsRow(
                "Kilit ekranı kelimesi",
                when {
                    lock?.wallpaperEnabled == true && lock?.notificationEnabled == true -> "Duvar kâğıdı · bildirim"
                    lock?.wallpaperEnabled == true -> "Duvar kâğıdı"
                    lock?.notificationEnabled == true -> "Bildirim"
                    else -> "Kapalı"
                },
                onClick = router::openLockSetup,
            )
            Divider()
            val present by remember { com.enesseval.kilitkelime.lock.WidgetPresence.flow(app) }.collectAsState(initial = null)
            SettingsRow("Widget nasıl eklenir?", onClick = {
                Analytics.signal(Analytics.Signal.WIDGET_PROMPT_TAPPED, mapOf("source" to "settings"))
                router.openLockSetup()
            }, trailing = {
                present?.let { added ->
                    if (!added) Box(Modifier.padding(end = 6.dp).size(8.dp).clip(androidx.compose.foundation.shape.CircleShape).background(c.amber))
                    Text(if (added) "Ekli" else "Ekli değil", style = KelimeType.ui(14.sp), color = c.ink2)
                }
                Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, null, tint = c.ink2)
            })
        }

        SettingsSection("HATIRLATMA VE TELAFFUZ") {
            SettingsToggle("Günlük hatırlatma", d.reminder != null) { on ->
                if (!on) {
                    scope.launch {
                        app.model.write("reminder") { db -> Settings.setInt(db, SettingKey.REMINDER_TIME, null) }
                        Reminder.schedule(context, null)
                    }
                } else if (Build.VERSION.SDK_INT >= 33 && !notificationsAllowed(context)) {
                    pendingReminder = d.reminder ?: ReminderAsk.DEFAULT_MINUTES
                    scope.launch { app.model.prefs.update { it.copy(notificationsRequested = true) } }
                    notifications.launch(Manifest.permission.POST_NOTIFICATIONS)
                } else {
                    scope.launch { setReminder(d.reminder ?: ReminderAsk.DEFAULT_MINUTES) }
                }
            }
            d.reminder?.let { minutes ->
                Divider()
                SettingsRow("Saat", Reminder.label(minutes), onClick = {
                    TimePickerDialog(context, { _, h, m -> scope.launch { setReminder(h * 60 + m) } }, minutes / 60, minutes % 60, true).show()
                })
            }
            Divider()
            SettingsToggle("Paylaşım önerileri", d.shareSuggestions) { on ->
                scope.launch { app.model.write("share-suggestions") { db -> com.enesseval.kilitkelime.core.review.ShareProgress.setEnabled(on, db) } }
            }
            Divider()
            SettingsToggle("Kampanya bildirimleri", d.campaignNotifications, detail = "İndirim ve özel tekliflerden haberdar ol") { on ->
                Analytics.signal(Analytics.Signal.CAMPAIGN_NOTIFICATIONS_TOGGLE, mapOf("on" to "$on"))
                scope.launch {
                    app.model.write("campaign-notifications") { db -> Settings.setBool(db, SettingKey.CAMPAIGN_NOTIFICATIONS, on) }
                    if (on) CampaignNotifier.tickSoon(context) else CampaignNotifier.cancel(context)
                }
            }
            Divider()
            SettingsRow("Ses ve hız", d.open.joinToString(", ") { it.name } + " · %.1f×".format(d.speechRate), onClick = { picker = "speech" })
        }

        SettingsSection("BAŞTAN BAŞLA") {
            RowText("İlerlemeyi sıfırla", c.amberInk) { confirm = "reset" }
        }

        SettingsSection("UYGULAMA") {
            if (WinterTheme.season(app.model.clock.today)) {
                // The first row sits right under the card's snow: a little more air round its two lines.
                Box(Modifier.padding(vertical = if (LocalSnow.current) 4.dp else 0.dp)) {
                    SettingsToggle(WinterTheme.TOGGLE, WinterTheme.chosen(lock?.winterTheme, androidx.compose.foundation.isSystemInDarkTheme()), detail = WinterTheme.TOGGLE_DETAIL) { on ->
                        Analytics.signal(Analytics.Signal.WINTER_TOGGLE, mapOf("on" to "$on"))
                        scope.launch { app.model.prefs.update { it.copy(winterTheme = on) } }
                    }
                }
                Divider()
            }
            AppIconRow()
            Divider()
            LinkRow("Uygulamayı değerlendir", Icons.Outlined.StarBorder) { scope.launch { com.enesseval.kilitkelime.store.AppReview.rateFromRow(app, activity) } }
            Divider()
            LinkRow("Arkadaşını davet et", Icons.Outlined.IosShare) { router.openInvite() }
            // Entering a friend's code: the first 7 days, until one is used (docs/V1_4_3_PLAN.md §3.2).
            if (canEnterCode) {
                Divider()
                LinkRow("Davet kodum var", Icons.Outlined.CardGiftcard) { enteringCode = true }
            }
            Divider()
            LinkRow("Öneri gönder", Icons.Outlined.ChatBubbleOutline) { router.openFeedback() }
            Divider()
            LinkRow("Gizlilik politikası", Icons.Outlined.PanTool) { open(PRIVACY_URL) }
            Divider()
            LinkRow("Kullanım koşulları", Icons.Outlined.Description) { open(TERMS_URL) }
            Divider()
            LinkRow("Satın alımları geri yükle", Icons.Outlined.Refresh) {
                scope.launch {
                    router.toast = app.purchases.restoreMessage(app.purchases.restore())
                }
            }
        }

        if (BuildConfig.DEBUG) com.enesseval.kilitkelime.dev.DevSection()

        Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.fillMaxWidth().padding(top = 4.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text("Kilit Kelime v${BuildConfig.VERSION_NAME}", style = KelimeType.ui(13.sp, FontWeight.SemiBold), color = c.ink2)
            Text("Kelime listesi: New General Service List, CC BY-SA 4.0", style = KelimeType.ui(12.sp), color = c.ink2, textAlign = TextAlign.Center)
            Text("İçerik yapay zekâ ile üretildi ve kontrol edildi", style = KelimeType.ui(12.sp), color = c.ink2, textAlign = TextAlign.Center)
        }
    }

    // Pickers.
    val d = data
    if (picker != null && d != null) {
        ModalBottomSheet(onDismissRequest = { picker = null }, containerColor = c.background) {
            Column(Modifier.padding(horizontal = 20.dp).navigationBarsPadding().padding(bottom = 16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                when (picker) {
                    "mode" -> Choice("Kilit ekranı görünümü", WidgetMode.entries, d.prefs.defaultWidgetMode, { it.label }, { if (d.english) it.detail else it.detail.replace("İngilizce", d.open.first().name) }) { mode ->
                        picker = null
                        scope.launch {
                            app.model.write("mode") { db -> Preferences.load(db).copy(defaultWidgetMode = mode).save(db) }
                            app.lockScreen.redrawWallpaper()
                        }
                    }
                    "content" -> Choice("Gösterilecekler", WidgetContent.entries, d.prefs.widgetContent, { it.label }, { null }) { content ->
                        picker = null
                        scope.launch { app.model.writeAndRequeue("content") { db -> Preferences.load(db).copy(widgetContent = content).save(db) } }
                    }
                    "level" -> Choice("Seviye", CEFRLevel.entries.toList(), d.prefs.level, { if (it in d.levels) it.raw else "${it.raw} · yakında" }, { null }) { level ->
                        if (level !in d.levels) return@Choice
                        picker = null
                        scope.launch { app.model.writeAndRequeue("level", keepCurrent = false) { db -> Curriculum.switchLevel(level, db) } }
                    }
                    "exam" -> Choice("Sınav", ExamCountdown.exams, d.goal?.exam ?: DeckID.YDS, { it.raw }, { null }) { exam ->
                        picker = null
                        scope.launch { app.model.write("exam") { db -> Goal.save(exam, d.goal?.date, db) } }
                    }
                    "goal" -> {
                        Text("Hedef", style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink)
                        GoalChips(d.goal, app.model.clock.today) { exam, date ->
                            picker = null
                            if (exam != null && d.goal == null) Analytics.send(Analytics.Event.examCountdown)
                            Analytics.signal(Analytics.Signal.GOAL_SELECTED, Goal.signal(exam, date, "profile"))
                            scope.launch {
                                app.model.write("exam") { db ->
                                    Goal.save(exam, date, db)
                                    Goal.asked(db)
                                }
                            }
                        }
                    }
                    "speech" -> Choice("Ses ve hız", listOf(0.8f, 0.9f, 1.0f), d.speechRate, { "%.1f×".format(it) }, { null }) { rate ->
                        picker = null
                        speaker.rate = rate
                        val sample = d.open.first().samples.firstOrNull()
                        if (d.english || sample == null) speaker.speak("reluctant")
                        else speaker.speak("${sample.first} ${sample.second}".trim(), code = d.open.first().code)
                        scope.launch { app.model.write("speech") { db -> Settings.set(db, SettingKey.SPEECH_RATE, rate.toString()) } }
                    }
                }
            }
        }
    }

    if (editing) {
        ModalBottomSheet(onDismissRequest = { editing = false }, containerColor = c.background) {
            var name by remember { mutableStateOf(account.profile?.displayName ?: "") }
            var username by remember { mutableStateOf(account.profile?.username ?: "") }
            var avatar by remember { mutableStateOf(account.profile?.avatar ?: "letter") }
            var error by remember { mutableStateOf<String?>(null) }
            Column(Modifier.padding(horizontal = 20.dp).navigationBarsPadding().padding(bottom = 16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Text("Profil", style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink)
                Text("Herkese açık listelerinin yanında adın ve avatarın görünür.", style = KelimeType.ui(13.sp), color = c.ink2)
                SearchFieldPlain(name, "Adın") { name = it.take(40) }
                SearchFieldPlain(username, "kullanici_adi") { username = it.take(20) }
                Text("Avatar", style = KelimeType.ui(13.sp, FontWeight.SemiBold), color = c.ink2)
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    for ((key, _) in AVATARS) {
                        Column(Modifier.clickable { avatar = key }.background(if (avatar == key) c.accentSoft else c.background).padding(4.dp)) {
                            Avatar(key, name.ifEmpty { username }, 40)
                        }
                    }
                }
                error?.let { Text(it, style = KelimeType.ui(13.sp), color = c.amberInk) }
                PrimaryButton("Kaydet") {
                    scope.launch {
                        error = app.account.updateProfile(name, username.ifBlank { null }, avatar)
                        if (error == null) editing = false
                    }
                }
            }
        }
    }

    when (confirm) {
        "reset" -> ConfirmDialog(
            "İlerlemen sıfırlansın mı?",
            "Öğrendiğin ve zorlandığın kelimeler, bölümler, bulmacalar ve seçimlerin silinir; seviyeni yeniden seçersin.",
            "Sıfırla ve baştan başla", onDismiss = { confirm = null },
        ) {
            confirm = null
            scope.launch { app.model.writeAndRequeue("reset", keepCurrent = false) { db -> ProgressReset.reset(db) } }
        }
        "signout" -> ConfirmDialog("Çıkış yapılsın mı?", "Listelerin bu cihazda kalır; paylaşımları kapanır.", "Çıkış yap", onDismiss = { confirm = null }) {
            confirm = null
            scope.launch { app.account.signOut() }
        }
        "delete" -> ConfirmDialog(
            "Hesabın silinsin mi?",
            "Hesabın, profilin ve sunucudaki listelerin silinir. Bu cihazdaki listeler ve ilerlemen kalır. Pro aboneliğini iptal etmek için Google Play › Ödemeler ve abonelikler'i kullan.",
            "Hesabı kalıcı olarak sil", onDismiss = { confirm = null },
        ) {
            confirm = null
            scope.launch { app.account.deleteAccount() }
        }
    }
}

@Composable
fun ConfirmDialog(title: String, text: String, action: String, onDismiss: () -> Unit, onConfirm: () -> Unit) {
    val c = Palette.current
    AlertDialog(
        onDismissRequest = onDismiss,
        containerColor = c.surface,
        title = { Text(title) },
        text = { Text(text) },
        confirmButton = { Text(action, color = c.amberInk, style = KelimeType.ui(15.sp, FontWeight.SemiBold), modifier = Modifier.clickable(onClick = onConfirm).padding(12.dp)) },
        dismissButton = { Text("Vazgeç", color = c.ink2, modifier = Modifier.clickable(onClick = onDismiss).padding(12.dp)) },
    )
}

@Composable
private fun <T> Choice(title: String, options: List<T>, selected: T, label: (T) -> String, detail: (T) -> String?, onPick: (T) -> Unit) {
    val c = Palette.current
    Text(title, style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink)
    SettingsSection("") {
        options.forEachIndexed { i, option ->
            if (i > 0) Divider()
            SettingsRow(label(option), detail(option), onClick = { onPick(option) }) {
                if (option == selected) Text("✓", style = KelimeType.ui(16.sp, FontWeight.Bold), color = c.accent)
            }
        }
    }
}

/** A full-width text row (iOS rowText / devButton). */
@Composable
private fun RowText(title: String, color: androidx.compose.ui.graphics.Color, onClick: () -> Unit) {
    Text(
        title, style = KelimeType.ui(15.sp), color = color,
        modifier = Modifier.fillMaxWidth().heightIn(min = 50.dp).clickable(onClick = onClick).padding(horizontal = 16.dp).wrapContentHeight(Alignment.CenterVertically),
    )
}

/** Icon, title and a chevron (iOS linkRow). */
@Composable
private fun LinkRow(title: String, icon: androidx.compose.ui.graphics.vector.ImageVector, onClick: () -> Unit) {
    val c = Palette.current
    Row(
        Modifier.fillMaxWidth().heightIn(min = 50.dp).clickable(onClick = onClick).padding(horizontal = 16.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Icon(icon, null, tint = c.ink2, modifier = Modifier.size(20.dp))
        Text(title, style = KelimeType.ui(15.sp), color = c.ink, modifier = Modifier.weight(1f))
        Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, null, tint = c.ink2.copy(alpha = 0.6f))
    }
}

private fun notificationsAllowed(context: android.content.Context) =
    androidx.core.content.ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) == android.content.pm.PackageManager.PERMISSION_GRANTED

/** Turkish label; no exact interval is promised (WorkManager and Doze decide the real moment). */
fun rotationTitle(interval: com.enesseval.kilitkelime.core.model.RotationInterval) = when (interval) {
    com.enesseval.kilitkelime.core.model.RotationInterval.THIRTY_MINUTES -> "Çok sık"
    com.enesseval.kilitkelime.core.model.RotationInterval.ONE_HOUR -> "Sık"
    com.enesseval.kilitkelime.core.model.RotationInterval.THREE_HOURS -> "Normal"
    com.enesseval.kilitkelime.core.model.RotationInterval.DAILY -> "Günde bir"
}

/** "Günde 4'e kadar yeni kelime": an upper bound, never a promise. */
fun rotationDetail(interval: com.enesseval.kilitkelime.core.model.RotationInterval) = when (interval) {
    com.enesseval.kilitkelime.core.model.RotationInterval.THREE_HOURS -> "Günde 4'e kadar yeni kelime"
    com.enesseval.kilitkelime.core.model.RotationInterval.ONE_HOUR -> "Günde 12'ye kadar yeni kelime"
    com.enesseval.kilitkelime.core.model.RotationInterval.THIRTY_MINUTES -> "Günde 24'e kadar yeni kelime"
    com.enesseval.kilitkelime.core.model.RotationInterval.DAILY -> "Günde bir yeni kelime"
}
