package com.enesseval.kilitkelime.ui.plan

import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import com.enesseval.kilitkelime.ui.paywall.NightSky
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.wrapContentHeight
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Bolt
import androidx.compose.material.icons.outlined.EventNote
import androidx.compose.material.icons.outlined.Extension
import androidx.compose.material.icons.outlined.Replay
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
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
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.BuildConfig
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.model.DeckID
import com.enesseval.kilitkelime.core.model.Goal
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import com.enesseval.kilitkelime.core.model.YDSPlan
import com.enesseval.kilitkelime.store.PurchaseManager
import com.enesseval.kilitkelime.store.campaignPrice
import com.enesseval.kilitkelime.ui.LocalActivity
import com.enesseval.kilitkelime.ui.LocalApp
import com.enesseval.kilitkelime.ui.LocalRouter
import com.enesseval.kilitkelime.ui.components.Gap
import com.enesseval.kilitkelime.ui.components.PrimaryButton
import com.enesseval.kilitkelime.ui.loadData
import com.enesseval.kilitkelime.ui.profile.PRIVACY_URL
import com.enesseval.kilitkelime.ui.profile.TERMS_URL
import com.enesseval.kilitkelime.ui.profile.rememberExamCountdownSetter
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette
import com.revenuecat.purchases.models.Price
import kotlinx.coroutines.launch

/** "149 TL"; other amounts and currencies as the campaign writes them. */
private fun planPrice(price: Price): String =
    if (price.currencyCode == "TRY" && price.amountMicros % 1_000_000 == 0L) "${price.amountMicros / 1_000_000} TL" else campaignPrice(price)

/** Whether the plan can be offered here: YDS is the goal, no Pro and no plan, the store has the product. */
@Composable
fun rememberPlanOffer(): Boolean {
    val app = LocalApp.current
    val pro by app.model.isPro.collectAsState()
    val owned by app.model.ydsPlan.collectAsState()
    val store by app.purchases.state.collectAsState()
    val sellable by loadData(pro, owned) { db ->
        YDSPlan.sellable(db, app.model.clock.now, pro, Goal.current(db, app.model.clock.today)?.exam)
    }
    return sellable == true && store.plan != null
}

/** The purchase sheet (docs/V1_4_3_PLAN.md §8.3), shown over whatever asked for it. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun YDSPlanHost() {
    val app = LocalApp.current
    val router = LocalRouter.current
    val activity = LocalActivity.current
    val context = LocalContext.current
    val c = Palette.current
    val scope = rememberCoroutineScope()
    // Held here, not in the sheet: the permission answer arrives after the sheet has closed.
    val setCountdown = rememberExamCountdownSetter()
    val source = router.planSource ?: return
    val store by app.purchases.state.collectAsState()
    var working by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) { app.purchases.loadProducts() }

    fun close() { router.planSource = null }

    /** The goal becomes YDS and the countdown is turned on. */
    suspend fun started(toast: String) {
        app.model.write("yds-plan") { db -> YDSPlan.adoptGoal(db, app.model.clock.today) }
        router.toast = toast
        close()
        if (router.nav.currentDestination?.route?.startsWith("paywall") == true) router.back()
        setCountdown(true)
    }

    val white = Color.White
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    ModalBottomSheet(onDismissRequest = ::close, containerColor = Color(0xFF080D24), sheetState = sheetState) {
        Box(Modifier.fillMaxWidth()) {
            // The moon sits at the top, above the text.
            NightSky(Modifier.matchParentSize(), moonTop = 8.dp)
            Column(
                Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).navigationBarsPadding().padding(horizontal = 20.dp).padding(bottom = 16.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp),
            ) {
                // The main paywall's hero: kicker, big serif headline, the reason.
                Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("YDS HAZIRLIK PLANI", style = KelimeType.ui(12.sp, FontWeight.Bold).copy(letterSpacing = 1.4.sp), color = c.accent)
                    Text(
                        YDSPlan.headline(app.model.clock.today), style = KelimeType.english(40.sp).copy(letterSpacing = (-0.8).sp),
                        color = white, textAlign = TextAlign.Center,
                    )
                    Text(YDSPlan.subtitle(app.model.clock.today), style = KelimeType.ui(15.sp), color = white.copy(alpha = 0.75f), textAlign = TextAlign.Center)
                }
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    for ((index, item) in YDSPlan.ITEMS.withIndex()) {
                        Row(
                            Modifier.fillMaxWidth().heightIn(min = 54.dp).clip(RoundedCornerShape(14.dp)).background(white.copy(alpha = 0.08f))
                                .border(1.dp, white.copy(alpha = 0.08f), RoundedCornerShape(14.dp)).padding(10.dp),
                            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp),
                        ) {
                            Box(Modifier.size(30.dp).clip(RoundedCornerShape(9.dp)).background(c.accent.copy(alpha = 0.18f)), contentAlignment = Alignment.Center) {
                                Icon(PLAN_ICONS[index % PLAN_ICONS.size], null, tint = c.accent, modifier = Modifier.size(16.dp))
                            }
                            Text(item, style = KelimeType.ui(14.sp, FontWeight.SemiBold), color = white)
                        }
                    }
                }
                val plan = store.plan
                val price = plan?.let { planPrice(it.product.price) } ?: "149,99 TL".takeIf { BuildConfig.DEBUG && source == "preview" }
                price?.let {
                    Text(
                        YDSPlan.priceLine(it), style = KelimeType.ui(15.sp, FontWeight.SemiBold), color = white,
                        textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth(),
                    )
                }
                // The main paywall's purchase button.
                Box(
                    Modifier.fillMaxWidth().heightIn(min = 56.dp).clip(RoundedCornerShape(14.dp)).background(c.accent).alpha(if (plan == null && !(BuildConfig.DEBUG && source == "preview")) 0.6f else 1f)
                        .clickable(enabled = plan != null && !working) {
                            if (plan == null) return@clickable
                            working = true
                            scope.launch {
                                when (app.purchases.purchasePlan(activity, plan, source)) {
                                    PurchaseManager.Result.PURCHASED -> started(YDSPlan.BOUGHT_TOAST)
                                    PurchaseManager.Result.PENDING -> router.toast = "Satın alma onay bekliyor"
                                    PurchaseManager.Result.CANCELLED -> app.purchases.state.value.error?.let { router.toast = it }
                                }
                                working = false
                            }
                        },
                    contentAlignment = Alignment.Center,
                ) {
                    if (working) CircularProgressIndicator(color = c.onAccent, strokeWidth = 2.dp, modifier = Modifier.size(22.dp))
                    else Text(YDSPlan.BUTTON, style = KelimeType.ui(16.sp, FontWeight.SemiBold), color = c.onAccent)
                }
                Text(
                    YDSPlan.ALL_PRO, style = KelimeType.ui(15.sp, FontWeight.SemiBold), color = white, textAlign = TextAlign.Center,
                    modifier = Modifier.fillMaxWidth().heightIn(min = 44.dp).clickable {
                        Analytics.signal(Analytics.Signal.YDSPLAN_PRO_TAPPED)
                        close()
                        router.showPaywall(PaywallTrigger.YDS_PLAN)
                    }.wrapContentHeight(),
                )
                Text(YDSPlan.LEGAL, style = KelimeType.ui(11.sp), color = white.copy(alpha = 0.6f), textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth())
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(18.dp, Alignment.CenterHorizontally)) {
                    SheetLink("Satın alımları geri yükle") {
                        scope.launch {
                            val pro = app.purchases.restore()
                            when {
                                app.model.ydsPlan.value -> started("Planın geri yüklendi")
                                pro -> { router.toast = "Pro geri yüklendi"; close() }
                                else -> router.toast = app.purchases.state.value.error ?: "Geri yüklenecek satın alma bulunamadı"
                            }
                        }
                    }
                    SheetLink("Kullanım koşulları") { context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(TERMS_URL))) }
                    SheetLink("Gizlilik") { context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(PRIVACY_URL))) }
                }
            }
        }
    }
}

private val PLAN_ICONS = listOf(Icons.Outlined.EventNote, Icons.Filled.Bolt, Icons.Outlined.Extension, Icons.Outlined.Replay)

@Composable
private fun SheetLink(title: String, onClick: () -> Unit) {
    Text(title, style = KelimeType.ui(12.sp, FontWeight.SemiBold), color = Color.White.copy(alpha = 0.6f), modifier = Modifier.clickable(onClick = onClick).padding(vertical = 8.dp))
}

/** A locked YDS feature: the plan when it can be bought, else the usual paywall. */
fun com.enesseval.kilitkelime.ui.AppRouter.planOrPaywall(offer: Boolean, source: String, trigger: PaywallTrigger) {
    if (offer) showPlan(source) else showPaywall(trigger)
}

/** For the exam card: only the YDS goal can get the plan. */
fun isPlanExam(exam: DeckID): Boolean = exam == DeckID.YDS
