package com.enesseval.kilitkelime.ui.paywall

import com.enesseval.kilitkelime.core.model.FirstYear
import androidx.compose.ui.text.style.TextDecoration
import com.enesseval.kilitkelime.analytics.Analytics
import androidx.compose.foundation.Canvas
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.material.icons.automirrored.outlined.ListAlt
import androidx.compose.material.icons.outlined.IosShare
import androidx.compose.material.icons.outlined.Explore
import androidx.compose.material.icons.outlined.EventNote
import androidx.compose.material.icons.filled.Bolt
import androidx.compose.material.icons.outlined.Extension
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.outlined.Circle
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.ui.draw.scale
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.geometry.Offset
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.wrapContentHeight
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.graphics.Color
import android.content.Intent
import android.net.Uri
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Close
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.core.model.PaywallText
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.material.icons.filled.Check
import androidx.compose.ui.platform.LocalDensity
import com.enesseval.kilitkelime.core.model.PriceLoad
import com.enesseval.kilitkelime.store.PurchaseManager
import com.enesseval.kilitkelime.ui.LocalActivity
import com.enesseval.kilitkelime.ui.LocalApp
import com.enesseval.kilitkelime.ui.LocalRouter
import com.enesseval.kilitkelime.ui.components.Divider
import com.enesseval.kilitkelime.ui.components.Gap
import com.enesseval.kilitkelime.ui.components.ProCorner
import com.enesseval.kilitkelime.ui.profile.PRIVACY_URL
import com.enesseval.kilitkelime.ui.profile.TERMS_URL
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette
import com.revenuecat.purchases.Package
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import java.text.NumberFormat
import java.util.Currency
import java.util.Locale

private enum class Plan(val title: String) { MONTHLY("Aylık"), ANNUAL("Yıllık"), LIFETIME("Ömür boyu") }

private fun subtitle(trigger: PaywallTrigger) = when (trigger) {
    PaywallTrigger.LISTS -> "Ücretsizde bir listen var. Pro ile istediğin kadar liste oluştur."
    PaywallTrigger.SHARE -> "Listeni gönder; açan herkes kendi widget'ına ekler."
    PaywallTrigger.ROTATION -> "Kilit ekranında gün boyu daha çok kelime."
    PaywallTrigger.PERSONAL_PUZZLE -> "Zorlandığın ve öğrendiğin kelimelerden karışık bir bulmaca."
    PaywallTrigger.ARCHIVE -> "Kaçırdığın günlerin bulmacalarını çöz."
    PaywallTrigger.EXAM_PLAN -> "Sınav gününe kadar her gün kaç kelime çalışman gerektiğini görelim."
    PaywallTrigger.DISCOVER -> "Diğer öğrencilerin hazırladığı listeleri ekle; widget'ında ve Hızlı Tekrar'da dönsün."
    PaywallTrigger.MOMENT -> "Birkaç gündür buradasın. Ücretsiz olan her şey öyle kalır; Pro daha fazlasını açar."
    PaywallTrigger.GARDEN -> "Gece ve Sonbahar temaları Pro ile açılır; bahçen ve Gündüz teması ücretsiz."
    PaywallTrigger.TRIAL_ENDED -> "3 günlük deneme bitti. Ücretsiz olan her şey öyle kalır; Pro hepsini yeniden açar."
    PaywallTrigger.MISTAKES -> "Zorlandığın kelimelerin hepsini tekrar et."
    PaywallTrigger.NEWYEAR -> "Ömür boyu Pro yılbaşına özel fiyatla."
    PaywallTrigger.GERMAN -> "Almanca kelimelerin tamamı Pro ile açılır."
    PaywallTrigger.YDS_PLAN, PaywallTrigger.AFTER_EXAM, PaywallTrigger.BASE -> "Kurs, sınav listeleri ve Hızlı Tekrar ücretsiz kalır; Pro bunlara ek özellikler açar."
}

private fun PurchaseManager.State.pkg(plan: Plan): Package? = when (plan) {
    Plan.MONTHLY -> monthly
    Plan.ANNUAL -> annual
    Plan.LIFETIME -> lifetime
}

private fun Package.price(): String = product.price.formatted

/** Play shows only offers the user is eligible for: a free phase means the trial applies. */
private fun Package.hasTrial(): Boolean = product.defaultOption?.freePhase != null

private fun Package.perMonth(): String? {
    val micros = product.price.amountMicros
    if (micros <= 0) return null
    val format = NumberFormat.getCurrencyInstance(Locale.forLanguageTag("tr-TR"))
    runCatching { format.currency = Currency.getInstance(product.price.currencyCode) }
    return format.format(micros / 12.0 / 1_000_000.0)
}

/** iOS OnboardingSky at night (the paywall's background): deep blue gradient, a fixed star field, the moon. */
@Composable
fun NightSky(modifier: Modifier = Modifier, moonTop: androidx.compose.ui.unit.Dp? = null) {
    Canvas(modifier.fillMaxSize()) {
        drawRect(Brush.verticalGradient(listOf(Color(0xFF080D24), Color(0xFF141738), Color(0xFF241F45))))
        var state = 7uL
        fun next(): ULong { state = state * 6364136223846793005uL + 1442695040888963407uL; return state shr 33 }
        repeat(70) {
            val x = (next() % 1000uL).toFloat() / 1000f * size.width
            val y = (next() % 1000uL).toFloat() / 1000f * size.height * 0.6f
            val r = ((next() % 3uL).toFloat() + 1f) * 0.6f * density / 2f
            val alpha = 0.35f + (next() % 60uL).toFloat() / 100f
            drawCircle(Color.White.copy(alpha = alpha.coerceAtMost(1f)), r, Offset(x, y))
        }
        val moon = Offset(size.width * 0.8f, moonTop?.toPx() ?: (size.height * 0.12f))
        drawCircle(Color(0xFFF2F0DB), 17.dp.toPx(), moon)
        drawCircle(Color(0xFF080D24), 15.dp.toPx(), moon + Offset(10.dp.toPx(), -6.dp.toPx()))
        drawRect(Brush.verticalGradient(listOf(Color.Transparent, Color.Black.copy(alpha = 0.55f)), startY = size.height / 2, endY = size.height))
    }
}

/**
 * The Pro paywall (port of `PaywallView.swift`): a night sky, the reason it opened first, what Pro
 * adds as tiles, the three plans as rows with the annual one chosen, and under the button what is
 * billed and when (Google Play subscription disclosure). Never shown on first launch.
 */
@Composable
fun PaywallScreen(trigger: PaywallTrigger) {
    val app = LocalApp.current
    val router = LocalRouter.current
    val activity = LocalActivity.current
    val context = LocalContext.current
    val c = Palette.current
    val scope = rememberCoroutineScope()
    val state by app.purchases.state.collectAsState()
    // The paywall closes on a purchase, not on the free trial (which also makes isPro true).
    val purchased by app.model.purchased.collectAsState()
    var plan by remember { mutableStateOf(if (trigger == PaywallTrigger.NEWYEAR) Plan.LIFETIME else Plan.ANNUAL) }
    var working by remember { mutableStateOf(false) }
    val planOffer = com.enesseval.kilitkelime.ui.plan.rememberPlanOffer()
    var appeared by remember { mutableStateOf(false) }

    // Sent at most once for one opening of the page, and only while it is open.
    var pricesFailedSent by androidx.compose.runtime.saveable.rememberSaveable { mutableStateOf(false) }
    LaunchedEffect(Unit) {
        appeared = true
        // Loads again if the launch's load failed, so the old failure is gone before this listens.
        app.purchases.loadProducts()
        app.purchases.state.collect { loaded ->
            PriceLoad.toReport(loaded.failure, pricesFailedSent)?.let { reason ->
                pricesFailedSent = true
                Analytics.signal(Analytics.Signal.PRICES_FAILED, mapOf("source" to trigger.raw, "reason" to reason))
            }
        }
    }
    LaunchedEffect(purchased) { if (purchased) router.back() }
    val openedAt = androidx.compose.runtime.saveable.rememberSaveable { android.os.SystemClock.elapsedRealtime() }
    androidx.compose.runtime.DisposableEffect(Unit) {
        onDispose {
            val preview = app.model.devPreview
            if (!activity.isChangingConfigurations && !app.model.purchased.value && !preview) {
                val seconds = (android.os.SystemClock.elapsedRealtime() - openedAt) / 1000
                Analytics.signal(Analytics.Signal.PAYWALL_DISMISSED, mapOf("source" to trigger.raw, "seconds" to "$seconds"))
            }
            if (preview && !activity.isChangingConfigurations) app.model.devPreview = false
        }
    }
    val trialSummary by com.enesseval.kilitkelime.ui.loadData(trigger) { db ->
        if (trigger == PaywallTrigger.TRIAL_ENDED) com.enesseval.kilitkelime.core.model.FreeTrial.summary(db, app.model.clock) else null
    }

    val germanWords by com.enesseval.kilitkelime.ui.loadData(Unit) { db -> com.enesseval.kilitkelime.core.content.GermanImporter.count(db) }

    // After the trial: the summary page first; "Pro'ya geç" opens the plans below.
    var plansOpen by remember { mutableStateOf(trigger != PaywallTrigger.TRIAL_ENDED) }
    if (!plansOpen) {
        val summary = trialSummary
        if (summary != null) {
            // Marked only once the page is really on screen; on the app's scope so closing it can't cancel.
            LaunchedEffect(Unit) {
                if (!app.model.devPreview) app.model.scope.launch { app.model.write("trial-summary") { db -> com.enesseval.kilitkelime.core.model.FreeTrial.markSummaryShown(db) } }
            }
            val annual = state.annual
            TrialEndedPage(
                summary,
                buyTitle = if (annual?.hasTrial() == true) "7 gün ücretsiz dene" else "Yıllık Pro'ya geç",
                priceLine = annual?.let { p -> p.perMonth()?.let { "Sonra yıllık ${p.price()} (ayda $it). İstediğin zaman iptal." } },
                working = working,
                button = PriceLoad.button(annual != null, state.packages.isNotEmpty(), state.failure != null),
                onRetry = { app.purchases.loadProducts() },
                onBuy = {
                    if (annual != null) {
                        working = true
                        scope.launch {
                            when (app.purchases.purchase(activity, annual, trigger)) {
                                PurchaseManager.Result.PENDING -> router.toast = "Satın alma onay bekliyor"
                                PurchaseManager.Result.CANCELLED -> app.purchases.state.value.error?.let { router.toast = it }
                                else -> {}
                            }
                            working = false
                        }
                    }
                },
                onPlans = { plansOpen = true },
                onContinue = { router.back() },
                onRestore = { scope.launch { router.toast = app.purchases.restoreMessage(app.purchases.restore()) } },
                onTerms = { context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(TERMS_URL))) },
                onPrivacy = { context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(PRIVACY_URL))) },
                german = germanWords ?: 0,
            )
        }
        else Box(Modifier.fillMaxSize().background(Color(0xFF080D24)))
        return
    }

    val selected = state.pkg(plan)
    fun choose(next: Plan) {
        plan = next
        val name = when (next) { Plan.MONTHLY -> "monthly"; Plan.ANNUAL -> "yearly"; Plan.LIFETIME -> "lifetime" }
        Analytics.signal(Analytics.Signal.PLAN_SELECTED, mapOf("plan" to name, "source" to trigger.raw))
    }
    val trial = state.annual?.hasTrial() == true
    // A cheaper first year instead of the trial, when that is what the store offers (§7.2).
    val intro = if (trial) null else state.annual?.product?.defaultOption?.introPhase?.price?.formatted
    val normal = state.annual?.price()
    val campaign = state.campaign
    val lifetimeDiscount = state.lifetime?.let { campaign?.discount(it.product.price.amountMicros, it.product.price.currencyCode) }
    val lifetimeWas = state.lifetime?.let { campaign?.was(it.product.price.amountMicros, it.product.price.currencyCode)?.let { was -> com.enesseval.kilitkelime.store.oldPriceLike(it.product.price, was) } }
    val cta = when (plan) {
        Plan.ANNUAL -> if (trial) "7 gün ücretsiz dene" else if (intro != null) FirstYear.BUTTON else state.annual?.let { "Abone ol · ${it.price()}/yıl" } ?: "Abone ol"
        Plan.MONTHLY -> state.monthly?.let { "Abone ol · ${it.price()}/ay" } ?: "Abone ol"
        Plan.LIFETIME -> state.lifetime?.let { "Satın al · ${it.price()}" } ?: "Satın al"
    }
    val words = when (plan) { Plan.MONTHLY -> PaywallText.Plan.MONTHLY; Plan.ANNUAL -> PaywallText.Plan.ANNUAL; Plan.LIFETIME -> PaywallText.Plan.LIFETIME }
    val firstYear = plan == Plan.ANNUAL && intro != null && normal != null
    // No price yet: no line that would have to name one.
    val billing = selected?.let { if (firstYear) FirstYear.note(intro!!, normal!!) else PaywallText.billing(words, it.price(), trial) }
    val legal = if (firstYear) FirstYear.legal(intro!!, normal!!) else PaywallText.legal(words, trial)
    // Null until counted, so the headline does not change under the eyes.
    val german = germanWords
    if (german == null) {
        Box(Modifier.fillMaxSize().background(c.background))
        return
    }

    BoxWithConstraints(Modifier.fillMaxSize().background(c.background)) {
        val fontScale = LocalDensity.current.fontScale
        // Small screens and large text: the lock card shrinks first, then the page scrolls; nothing is cut.
        val tight = maxHeight < 760.dp || fontScale > 1.15f
        val stacked = fontScale > 1.3f || maxWidth < 340.dp
        val small: @Composable () -> Unit = {
            Text(legal, style = KelimeType.ui(11.sp), color = c.ink2, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth())
            if (trigger == PaywallTrigger.TRIAL_ENDED) {
                Text(
                    "Ücretsiz devam et", style = KelimeType.ui(15.sp, FontWeight.SemiBold), color = c.ink,
                    modifier = Modifier.heightIn(min = 44.dp).clickable { router.back() }.wrapContentHeight(),
                )
            }
            Row(Modifier.heightIn(min = 30.dp), horizontalArrangement = Arrangement.spacedBy(18.dp), verticalAlignment = Alignment.CenterVertically) {
                Link("Geri yükle") {
                    scope.launch { router.toast = app.purchases.restoreMessage(app.purchases.restore()) }
                }
                Link("Koşullar") { context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(TERMS_URL))) }
                Link("Gizlilik") { context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(PRIVACY_URL))) }
            }
        }
        Column(Modifier.fillMaxSize().statusBarsPadding()) {
            Column(
                Modifier.weight(1f).verticalScroll(rememberScrollState()).padding(horizontal = 20.dp).padding(top = if (tight) 14.dp else 28.dp, bottom = 12.dp),
                verticalArrangement = Arrangement.spacedBy(if (tight) 12.dp else 18.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text(
                        PaywallText.headline(trigger, german), style = KelimeType.english(if (tight) 28.sp else 33.sp).copy(letterSpacing = (-0.8).sp),
                        color = c.ink, textAlign = TextAlign.Center, modifier = Modifier.padding(horizontal = 40.dp),
                    )
                    Text(PaywallText.germanSubtitle(trigger, german) ?: subtitle(trigger), style = KelimeType.ui(15.sp), color = c.ink2, textAlign = TextAlign.Center)
                }
                campaign?.let {
                    Text(
                        it.paywallStrip, style = KelimeType.ui(13.sp, FontWeight.SemiBold), color = c.accent, textAlign = TextAlign.Center,
                        modifier = Modifier.fillMaxWidth().clip(CircleShape).background(c.accentSoft).padding(vertical = 6.dp, horizontal = 12.dp),
                    )
                }
                LockCard(app.model.clock.today, german > 0, compact = tight)
                Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    for (line in PaywallText.bullets(trigger, german)) Bullet(line)
                }
                val cards: List<@Composable (Modifier) -> Unit> = listOf(
                    { m -> PlanCard("Aylık", state.monthly?.price(), "her ay", null, plan == Plan.MONTHLY, state.loading, m) { choose(Plan.MONTHLY) } },
                    { m ->
                        PlanCard(
                            "Yıllık", state.annual?.price(),
                            intro?.let { "ilk yıl $it" } ?: state.annual?.perMonth()?.let { "ayda $it" } ?: "her yıl",
                            state.annualSaving?.let { "%$it tasarruf" }, plan == Plan.ANNUAL, state.loading, m,
                        ) { choose(Plan.ANNUAL) }
                    },
                    { m ->
                        PlanCard(
                            "Ömür boyu", state.lifetime?.price(), "tek ödeme", lifetimeDiscount?.let { "%$it indirim" },
                            plan == Plan.LIFETIME, state.loading, m, oldPrice = lifetimeWas,
                        ) { choose(Plan.LIFETIME) }
                    },
                )
                if (stacked) {
                    Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(10.dp)) { cards.forEach { it(Modifier.fillMaxWidth()) } }
                } else {
                    Row(Modifier.fillMaxWidth().height(IntrinsicSize.Min), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        cards.forEach { it(Modifier.weight(1f).fillMaxHeight()) }
                    }
                }
                if (planOffer) {
                    Text(
                        com.enesseval.kilitkelime.core.model.YDSPlan.paywallLink(state.plan?.let { com.enesseval.kilitkelime.store.campaignPrice(it.product.price) }.orEmpty()), style = KelimeType.ui(13.sp, FontWeight.SemiBold), color = c.accent,
                        textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth().heightIn(min = 44.dp).clickable { router.showPlan("paywall") }.wrapContentHeight(),
                    )
                }
                if (tight) small()
            }
            // Pinned: the button and what is billed. The small print stays with them where there is room.
            Column(
                Modifier.fillMaxWidth().background(c.background).navigationBarsPadding().padding(horizontal = 20.dp).padding(top = 8.dp, bottom = 8.dp),
                horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(6.dp),
            ) {
                PriceButton(
                    PriceLoad.button(selected != null, state.packages.isNotEmpty(), state.failure != null), cta, working,
                    onBuy = {
                        selected?.let { p ->
                            working = true
                            scope.launch {
                                when (app.purchases.purchase(activity, p, trigger)) {
                                    PurchaseManager.Result.PENDING -> router.toast = "Satın alma onay bekliyor"
                                    PurchaseManager.Result.CANCELLED -> state.error?.let { router.toast = it }
                                    else -> {}
                                }
                                working = false
                            }
                        }
                    },
                    onRetry = { app.purchases.loadProducts() },
                    noteColor = c.ink2,
                )
                billing?.let { Text(it, style = KelimeType.ui(13.5.sp, FontWeight.SemiBold), color = c.ink, textAlign = TextAlign.Center) }
                if (!tight) small()
            }
        }
        Box(Modifier.statusBarsPadding().padding(horizontal = 12.dp, vertical = 8.dp).align(Alignment.TopEnd)) {
            Box(
                Modifier.size(44.dp).clickable { router.back() }.semantics { contentDescription = "Kapat" },
                contentAlignment = Alignment.Center,
            ) {
                Box(Modifier.size(34.dp).clip(CircleShape).background(c.surface2), contentAlignment = Alignment.Center) {
                    Icon(Icons.Default.Close, null, tint = c.ink2, modifier = Modifier.size(18.dp))
                }
            }
        }
    }
}

private data class SamplePair(val english: String, val englishMeaning: String, val german: String, val article: String, val germanMeaning: String)

private val samples = listOf(
    SamplePair("thrive", "gelişmek", "Schlüssel", "der", "anahtar"),
    SamplePair("eager", "istekli", "Reise", "die", "yolculuk"),
    SamplePair("vivid", "canlı", "Geschenk", "das", "hediye"),
)

/** A lock screen with a word of each language, night blue in both themes; three pairs take turns. */
@Composable
private fun LockCard(today: java.time.LocalDate, german: Boolean, compact: Boolean) {
    var index by remember { mutableStateOf(0) }
    val still = com.enesseval.kilitkelime.ui.components.rememberReduceMotion()
    LaunchedEffect(still) {
        while (!still) {
            delay(2500)
            index = (index + 1) % samples.size
        }
    }
    val pair = samples[index]
    Column(
        Modifier.fillMaxWidth().clip(RoundedCornerShape(30.dp))
            .background(Brush.verticalGradient(listOf(Color(0xFF26375E), Color(0xFF5D6F9F), Color(0xFFC39A86))))
            .padding(horizontal = 16.dp, vertical = if (compact) 10.dp else 18.dp),
        horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(if (compact) 6.dp else 10.dp),
    ) {
        if (!compact) {
            Text(today.format(java.time.format.DateTimeFormatter.ofPattern("d MMMM EEEE", com.enesseval.kilitkelime.ui.components.TR)), style = KelimeType.ui(13.sp), color = Color.White.copy(alpha = 0.9f))
            Text("09:41", style = KelimeType.english(56.sp).copy(letterSpacing = (-2).sp), color = Color.White)
        }
        SampleCard(null, pair.english, pair.englishMeaning, compact)
        if (german) SampleCard(pair.article, pair.german, pair.germanMeaning, compact)
    }
}

@Composable
private fun SampleCard(article: String?, word: String, meaning: String, compact: Boolean) {
    Column(
        Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(Color.White.copy(alpha = 0.17f))
            .border(1.dp, Color.White.copy(alpha = 0.18f), RoundedCornerShape(16.dp)).padding(horizontal = 14.dp, vertical = if (compact) 6.dp else 11.dp),
    ) {
        Text(listOfNotNull(article, word).joinToString(" "), style = KelimeType.english(if (compact) 19.sp else 24.sp), color = Color.White)
        Text(meaning, style = KelimeType.ui(13.sp), color = Color.White.copy(alpha = 0.82f))
    }
}

@Composable
private fun Bullet(text: String) {
    val c = Palette.current
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        Box(Modifier.size(21.dp).clip(CircleShape).background(c.greenBackground), contentAlignment = Alignment.Center) {
            Icon(Icons.Default.Check, null, tint = c.greenInk, modifier = Modifier.size(14.dp))
        }
        Text(text, style = KelimeType.ui(15.sp, FontWeight.Medium), color = c.ink, modifier = Modifier.weight(1f))
    }
}

@Composable
private fun PlanCard(
    title: String, price: String?, note: String, badge: String?, selected: Boolean, loading: Boolean, modifier: Modifier,
    oldPrice: String? = null, onClick: () -> Unit,
) {
    val c = Palette.current
    Column(
        modifier.clip(RoundedCornerShape(18.dp)).background(if (selected) c.accentSoft else c.surface)
            .border(if (selected) 2.dp else 1.dp, if (selected) c.accent else c.line, RoundedCornerShape(18.dp))
            .clickable(onClick = onClick).padding(horizontal = 6.dp, vertical = 10.dp).semantics(mergeDescendants = true) { this.selected = selected },
        horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(3.dp),
    ) {
        badge?.let {
            Text(it, style = KelimeType.ui(10.5.sp, FontWeight.Bold), color = c.greenInk, textAlign = TextAlign.Center, modifier = Modifier.clip(CircleShape).background(c.greenBackground).padding(vertical = 2.dp, horizontal = 8.dp))
        }
        Text(title, style = KelimeType.ui(13.sp, FontWeight.SemiBold), color = c.ink2, textAlign = TextAlign.Center)
        oldPrice?.let { Text(it, style = KelimeType.ui(12.sp).copy(textDecoration = TextDecoration.LineThrough), color = c.ink2, textAlign = TextAlign.Center) }
        when {
            price != null -> Text(price, style = KelimeType.ui(17.sp, FontWeight.Bold), color = c.ink, textAlign = TextAlign.Center)
            loading -> CircularProgressIndicator(color = c.ink2, strokeWidth = 2.dp, modifier = Modifier.size(18.dp))
            else -> Text("—", style = KelimeType.ui(17.sp, FontWeight.Bold), color = c.ink2)
        }
        Text(note, style = KelimeType.ui(11.sp), color = c.ink2, textAlign = TextAlign.Center)
    }
}

@Composable
private fun Link(title: String, onClick: () -> Unit) {
    Text(title, style = KelimeType.ui(12.sp, FontWeight.SemiBold), color = Palette.current.ink2, modifier = Modifier.clickable(onClick = onClick).padding(vertical = 6.dp))
}
