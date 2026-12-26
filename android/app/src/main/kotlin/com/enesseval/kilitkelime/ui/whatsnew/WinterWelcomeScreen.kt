package com.enesseval.kilitkelime.ui.whatsnew

import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.BackHandler
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.core.model.WhatsNew
import com.enesseval.kilitkelime.core.model.WinterTheme
import com.enesseval.kilitkelime.store.campaignPrice
import com.enesseval.kilitkelime.ui.LocalApp
import com.enesseval.kilitkelime.ui.LocalRouter
import com.enesseval.kilitkelime.ui.components.Gap
import com.enesseval.kilitkelime.ui.components.LocalSnow
import com.enesseval.kilitkelime.ui.components.SnowFall
import com.enesseval.kilitkelime.ui.components.snowCard
import com.enesseval.kilitkelime.ui.loadData
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

private val ground = Brush.verticalGradient(listOf(Color(0xFF123524), Color(0xFF0C2117)))
private val ink = Color(0xFFF4F1EA)
private val soft = Color(0xFFB9CBBF)
private val gold = Color(0xFFF2C14E)

/**
 * "Kar yağdı" (docs/SYNC.md, "1.4.4 ekleri" §7): one page, always dark, shown once after the update to 1.4.4.
 * The seen mark is written as it opens, and it also retires the one-time theme card on Bugün.
 * [preview] (Geliştirici) writes and sends nothing.
 */
@Composable
fun WinterWelcomeScreen(preview: Boolean) {
    val app = LocalApp.current
    val router = LocalRouter.current
    val phoneDark = isSystemInDarkTheme()
    val lock by app.model.prefs.flow.collectAsState(initial = null)
    val store by app.purchases.state.collectAsState()
    val owner by loadData(store.campaign) { db -> Settings.bool(db, SettingKey.LIFETIME_OWNER) }
    var closed by remember { mutableStateOf(false) }

    LaunchedEffect(Unit) {
        com.enesseval.kilitkelime.analytics.CrashLog.screen = "whatsnew"
        if (preview) return@LaunchedEffect
        app.model.winterWelcomeShown = true
        app.model.read { db -> WhatsNew.markSeen(db) }
        app.model.prefs.update { it.copy(winterOfferClosed = true) }
        Analytics.signal(Analytics.Signal.WHATSNEW_SHOWN, mapOf("version" to WhatsNew.WINTER_VERSION))
    }

    // Light status bar icons on the green ground, whatever the app shows otherwise.
    val activity = LocalContext.current as? ComponentActivity
    val dark by rememberUpdatedState(Palette.current.isDark)
    DisposableEffect(Unit) {
        val clear = android.graphics.Color.TRANSPARENT
        activity?.enableEdgeToEdge(SystemBarStyle.dark(clear), SystemBarStyle.dark(clear))
        onDispose {
            if (!dark) activity?.enableEdgeToEdge(SystemBarStyle.light(clear, clear), SystemBarStyle.light(clear, clear))
        }
    }

    fun close(action: String, then: () -> Unit = {}) {
        if (closed) return
        closed = true
        if (!preview) {
            Analytics.signal(Analytics.Signal.WHATSNEW_CLOSED, mapOf("version" to WhatsNew.WINTER_VERSION, "action" to action))
        }
        router.back()
        then()
    }

    // Until the choice is read, the page does not know which buttons it has.
    val settings = lock ?: return Box(Modifier.fillMaxSize().background(ground))
    val already = remember { WinterTheme.chosen(settings.winterTheme, phoneDark) }
    BackHandler { close(if (already) "ok" else "later") }

    val today = app.model.clock.today
    val campaign = store.campaign
    val product = store.lifetime?.product?.price
    // The line keeps its place from the start while the store is still loading, so nothing moves when it arrives.
    var reserved by remember { mutableStateOf(false) }
    if ((store.loading || campaign != null) && owner != true) reserved = true
    val line = if (campaign != null && product != null && owner == false) {
        WhatsNew.winterPriceLine(campaignPrice(product), campaign.was(product.amountMicros, product.currencyCode))
    } else null

    Box(Modifier.fillMaxSize().background(ground)) {
        SnowFall(Modifier.fillMaxWidth().height(420.dp))
        CompositionLocalProvider(LocalSnow provides true) {
            Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().padding(horizontal = 24.dp)) {
                Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState()), horizontalAlignment = Alignment.CenterHorizontally) {
                    Gap(56.dp)
                    Column(
                        Modifier.snowCard(24.dp, rise = 8.dp).fillMaxWidth().clip(RoundedCornerShape(24.dp))
                            .background(Color(0xFF1B1916)).padding(vertical = 36.dp, horizontal = 20.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                    ) {
                        Text("snowflake", style = KelimeType.english(46.sp), color = ink, textAlign = TextAlign.Center)
                        Gap(6.dp)
                        Text("kar tanesi", style = KelimeType.ui(18.sp), color = soft, textAlign = TextAlign.Center)
                    }
                    Gap(32.dp)
                    Text(WhatsNew.WINTER_TITLE, style = KelimeType.ui(30.sp, FontWeight.Bold), color = ink, textAlign = TextAlign.Center)
                    Gap(10.dp)
                    Text(WhatsNew.WINTER_TEXT, style = KelimeType.ui(16.sp), color = soft, textAlign = TextAlign.Center)
                    if (reserved) {
                        Gap(20.dp)
                        // A gift box with its own filled button (user decision 2026-12-26): the bare gold line was too easy to miss.
                        Column(
                            (if (line != null) Modifier else Modifier.alpha(0f).clearAndSetSemantics {})
                                .fillMaxWidth().clip(RoundedCornerShape(18.dp)).background(gold.copy(alpha = 0.10f))
                                .border(1.5.dp, gold, RoundedCornerShape(18.dp))
                                .then(if (line != null) Modifier.clickable(role = Role.Button) {
                                    val scope = MainScope()
                                    close("campaign") {
                                        // After the page has gone.
                                        scope.launch {
                                            delay(400)
                                            router.showPaywall(PaywallTrigger.NEWYEAR)
                                        }
                                    }
                                } else Modifier).padding(16.dp),
                            horizontalAlignment = Alignment.CenterHorizontally,
                        ) {
                            // The amount and "TL" stay on one line.
                            val text = (line ?: WhatsNew.winterPriceLine("499,99 TL", "699,99 TL")).replace(" TL", "\u00A0TL")
                            Text(text, style = KelimeType.ui(16.sp, FontWeight.SemiBold), color = ink, textAlign = TextAlign.Center)
                            Gap(12.dp)
                            Box(
                                Modifier.fillMaxWidth().heightIn(min = 48.dp).clip(RoundedCornerShape(12.dp)).background(gold)
                                    .padding(horizontal = 16.dp, vertical = 8.dp),
                                contentAlignment = Alignment.Center,
                            ) { Text(WhatsNew.WINTER_LOOK, style = KelimeType.ui(17.sp, FontWeight.Bold), color = Color(0xFF1B1916)) }
                        }
                    }
                    Gap(16.dp)
                }
                if (already) {
                    MainButton(WhatsNew.WINTER_GO_ON) { close("ok") }
                } else {
                    MainButton(WhatsNew.WINTER_TURN_ON) {
                        close("winterOn") {
                            if (!preview) MainScope().launch { app.model.prefs.update { it.copy(winterTheme = true) } }
                        }
                    }
                    Text(
                        WhatsNew.WINTER_LATER, style = KelimeType.ui(16.sp, FontWeight.Medium), color = ink, textAlign = TextAlign.Center,
                        modifier = Modifier.fillMaxWidth().clickable(role = Role.Button) { close("later") }.padding(vertical = 12.dp),
                    )
                    Text(WhatsNew.WINTER_NOTE, style = KelimeType.ui(12.sp), color = soft, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth())
                }
                Gap(16.dp)
            }
        }
    }
}

/** The page is always on the dark green, so its button has colours of its own. */
@Composable
private fun MainButton(text: String, onClick: () -> Unit) {
    Box(
        Modifier.fillMaxWidth().heightIn(min = 54.dp).clip(RoundedCornerShape(14.dp)).background(ink)
            .clickable(role = Role.Button, onClick = onClick).padding(horizontal = 16.dp, vertical = 8.dp),
        contentAlignment = Alignment.Center,
    ) { Text(text, style = KelimeType.ui(16.sp, FontWeight.SemiBold), color = Color(0xFF123524), textAlign = TextAlign.Center) }
}
