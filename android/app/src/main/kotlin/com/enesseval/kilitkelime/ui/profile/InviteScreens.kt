package com.enesseval.kilitkelime.ui.profile

import com.enesseval.kilitkelime.ui.components.snowCard
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedTextField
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
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.review.ClaimResult
import com.enesseval.kilitkelime.core.review.InviteRules
import com.enesseval.kilitkelime.store.ShareSheetLauncher
import com.enesseval.kilitkelime.ui.LocalApp
import com.enesseval.kilitkelime.ui.components.Gap
import com.enesseval.kilitkelime.ui.components.PrimaryButton
import com.enesseval.kilitkelime.ui.components.PushedScreen
import com.enesseval.kilitkelime.ui.components.TintedButton
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette
import kotlinx.coroutines.launch

/** Profil › "Arkadaşını davet et" (docs/V1_4_3_PLAN.md §3.2). */
@Composable
fun InviteScreen() {
    val app = LocalApp.current
    val context = LocalContext.current
    val c = Palette.current
    val scope = rememberCoroutineScope()
    val status by app.invites.status.collectAsState()
    var failed by remember { mutableStateOf(false) }
    var copied by remember { mutableStateOf(false) }

    suspend fun load() {
        failed = false
        failed = !app.invites.refresh(force = true)
    }
    LaunchedEffect(Unit) {
        Analytics.signal(Analytics.Signal.INVITE_OPENED)
        load()
    }

    PushedScreen("") {
        Text(InviteRules.TITLE, style = KelimeType.english(34.sp), color = c.ink)
        Gap(8.dp)
        Text(InviteRules.SUBTITLE, style = KelimeType.ui(15.sp), color = c.ink2)
        Gap(24.dp)
        val s = status
        if (s == null) {
            Text(if (failed) ClaimResult.ERROR.message else "Kodun hazırlanıyor…", style = KelimeType.ui(15.sp), color = c.ink2)
            if (failed) {
                Gap(12.dp)
                TintedButton("Tekrar dene") { scope.launch { load() } }
            }
            return@PushedScreen
        }
        Column(
            Modifier.snowCard(16.dp).fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(c.surface).clickable {
                val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                clipboard.setPrimaryClip(ClipData.newPlainText("Davet kodu", s.code))
                copied = true
                Analytics.signal(Analytics.Signal.INVITE_CODE_COPIED)
            }.padding(vertical = 22.dp),
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            Text(s.code, style = KelimeType.ui(36.sp, FontWeight.Bold).copy(letterSpacing = 6.sp), color = c.ink, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth())
            Text(if (copied) "Kopyalandı" else "Kopyalamak için dokun", style = KelimeType.ui(13.sp), color = c.ink2, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth())
        }
        Gap(14.dp)
        PrimaryButton("Davet linkini paylaş", height = 52.dp) { ShareSheetLauncher.invite(context, InviteRules.shareText(s.code)) }
        InviteRules.statusLine(s.joined, s.weeks, s.capped)?.let {
            Gap(14.dp)
            Text(it, style = KelimeType.ui(14.sp, FontWeight.SemiBold), color = c.greenInk, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth())
        }
    }
}

/** "Davet kodun var mı?": the code field and the server's answer. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun InviteCodeSheet(onDismiss: () -> Unit) {
    val app = LocalApp.current
    val c = Palette.current
    val scope = rememberCoroutineScope()
    var input by remember { mutableStateOf("") }
    var busy by remember { mutableStateOf(false) }
    var result by remember { mutableStateOf<ClaimResult?>(null) }

    fun use() {
        if (busy || input.length != InviteRules.LENGTH) return
        busy = true
        result = null
        scope.launch {
            result = app.invites.claim(input)
            busy = false
        }
    }

    ModalBottomSheet(onDismissRequest = onDismiss, containerColor = c.background, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)) {
        Column(Modifier.padding(horizontal = 20.dp).imePadding().navigationBarsPadding().padding(bottom = 16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Text("Davet kodun var mı?", style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink)
            val done = result?.accepted == true
            if (!done) {
                OutlinedTextField(
                    input,
                    { input = InviteRules.normalize(it).take(InviteRules.LENGTH) },
                    modifier = Modifier.fillMaxWidth(),
                    singleLine = true,
                    placeholder = { Text("6 harfli kod") },
                    keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Characters, autoCorrectEnabled = false, imeAction = ImeAction.Done),
                    keyboardActions = KeyboardActions(onDone = { use() }),
                )
            }
            result?.let { Text(it.message, style = KelimeType.ui(14.sp), color = if (it.accepted) c.greenInk else c.amberInk) }
            if (done) PrimaryButton("Tamam", onClick = onDismiss)
            else PrimaryButton(if (busy) "…" else "Kullan", enabled = !busy && input.length == InviteRules.LENGTH) { use() }
        }
    }
}
