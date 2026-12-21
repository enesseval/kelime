package com.enesseval.kilitkelime.ui.share

import android.content.Context
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.wrapContentHeight
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.KilitKelimeApp
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.review.ShareCandidate
import com.enesseval.kilitkelime.core.review.ShareMomentPolicy
import com.enesseval.kilitkelime.core.review.ShareProgress
import com.enesseval.kilitkelime.core.review.ShareSnapshot
import com.enesseval.kilitkelime.core.review.ShareTexts
import com.enesseval.kilitkelime.ui.LocalApp
import com.enesseval.kilitkelime.ui.components.PrimaryButton
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette
import com.enesseval.kilitkelime.ui.word.ShareCard
import java.time.Instant
import kotlinx.coroutines.launch

/**
 * One result screen's share suggestion (docs/V1_4_3_PLAN.md §2): [start] when the round opens,
 * [finish] once its result is saved. Leaving the screen forgets it.
 */
class ShareSlot(private val app: KilitKelimeApp) {
    private var before: ShareSnapshot? = null
    var prompt by mutableStateOf<ShareCandidate?>(null)
        private set

    suspend fun start() {
        prompt = null
        val pro = app.model.isPro.value
        before = app.model.read { db -> ShareProgress.snapshot(db, app.model.clock, pro) }
    }

    /** Asks the rules about what this round reached, plus [extra] (a perfect round, a puzzle, a week). */
    suspend fun finish(extra: ShareCandidate? = null) {
        if (app.model.devPreview) return
        val pro = app.model.isPro.value
        val zone = app.model.clock.zone
        val installed = app.packageManager.getPackageInfo(app.packageName, 0).firstInstallTime
        val paywall = app.model.prefs.current().paywallLast
        val today = app.model.clock.today
        fun day(ms: Long) = Instant.ofEpochMilli(ms).atZone(zone).toLocalDate()
        val start = before
        val ask = app.model.read { db ->
            val reached = start?.let { ShareProgress.candidates(it, ShareProgress.snapshot(db, app.model.clock, pro)) }.orEmpty()
            db.transaction {
                ShareProgress.ask(reached + listOfNotNull(extra), db, today, day(installed), paywall > 0 && day(paywall) == today)
            }
        } ?: return
        Analytics.signal(Analytics.Signal.SHARE_PROMPT_SHOWN, mapOf("moment" to ask.moment.raw))
        prompt = ask
    }

    suspend fun dismiss() {
        val shown = prompt ?: return
        prompt = null
        Analytics.signal(Analytics.Signal.SHARE_PROMPT_DISMISSED, mapOf("moment" to shown.moment.raw))
        app.model.read { db -> ShareProgress.save(ShareMomentPolicy.declined(ShareProgress.load(db), app.model.clock.today), db) }
    }

    fun share(context: Context, content: (() -> ShareCard.Content)?) {
        val shown = prompt ?: return
        val card = ShareTexts.milestone(shown)?.let { ShareCard.Content.Milestone(it.label, it.number, it.line) }
            ?: content?.invoke() ?: return
        Analytics.signal(Analytics.Signal.SHARE_PROMPT_TAPPED, mapOf("moment" to shown.moment.raw))
        ShareCard.share(context, card, ShareCard.Look.LIGHT, moment = shown.moment.raw, text = ShareTexts.text(shown), fromPrompt = true)
    }
}

@Composable
fun rememberShareSlot(key: Any? = Unit): ShareSlot {
    val app = LocalApp.current
    return remember(key) { ShareSlot(app) }
}

/**
 * The card under a result: not a dialog. [content] draws the moment's own card (result, puzzle,
 * week); milestones bring theirs.
 */
@Composable
fun SharePromptCard(slot: ShareSlot, modifier: Modifier = Modifier, content: (() -> ShareCard.Content)? = null) {
    val shown = slot.prompt ?: return
    val c = Palette.current
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    Column(
        modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(c.accentSoft).padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(6.dp),
    ) {
        Text(ShareTexts.title(shown), style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink)
        Text(ShareTexts.SUBTITLE, style = KelimeType.ui(13.sp), color = c.ink2)
        PrimaryButton("Paylaş", height = 46.dp) { slot.share(context, content) }
        Text(
            "Şimdi değil", style = KelimeType.ui(15.sp, FontWeight.SemiBold), color = c.ink2, textAlign = TextAlign.Center,
            modifier = Modifier.fillMaxWidth().heightIn(min = 44.dp).clickable { scope.launch { slot.dismiss() } }.wrapContentHeight(),
        )
    }
}
