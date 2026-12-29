package com.enesseval.kilitkelime.ui.whatsnew

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.model.WhatsNew
import com.enesseval.kilitkelime.ui.LocalApp
import com.enesseval.kilitkelime.ui.LocalRouter
import com.enesseval.kilitkelime.ui.components.Gap
import com.enesseval.kilitkelime.ui.components.PrimaryButton
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette

/**
 * "Almanca geldi" (docs/V1_5_PLAN.md §4): one page, once, after the update to 1.5. The seen mark is written
 * as it opens. [preview] (Geliştirici) writes and sends nothing.
 */
@Composable
fun GermanWelcomeScreen(preview: Boolean) {
    val app = LocalApp.current
    val router = LocalRouter.current
    val c = Palette.current
    var closed by remember { mutableStateOf(false) }

    LaunchedEffect(Unit) {
        com.enesseval.kilitkelime.analytics.CrashLog.screen = "whatsnew"
        if (preview) return@LaunchedEffect
        app.model.germanWelcomeShown = true
        app.model.read { db -> WhatsNew.markSeen(db) }
        Analytics.signal(Analytics.Signal.WHATSNEW_SHOWN, mapOf("version" to WhatsNew.GERMAN_VERSION))
    }

    fun close(action: String, then: () -> Unit = {}) {
        if (closed) return
        closed = true
        if (!preview) {
            Analytics.signal(Analytics.Signal.WHATSNEW_CLOSED, mapOf("version" to WhatsNew.GERMAN_VERSION, "action" to action))
        }
        router.back()
        then()
    }
    BackHandler { close("later") }

    Column(Modifier.fillMaxSize().background(c.background).statusBarsPadding().navigationBarsPadding().padding(horizontal = 24.dp)) {
        Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState()), horizontalAlignment = Alignment.CenterHorizontally) {
            Gap(56.dp)
            Column(
                Modifier.fillMaxWidth().clip(RoundedCornerShape(24.dp)).background(c.surface).border(1.dp, c.line, RoundedCornerShape(24.dp))
                    .padding(vertical = 36.dp, horizontal = 20.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                Text(
                    buildAnnotatedString {
                        withStyle(SpanStyle(color = c.accent)) { append("der") }
                        append(" Schlüssel")
                    },
                    style = KelimeType.english(40.sp), color = c.ink, textAlign = TextAlign.Center,
                )
                Gap(6.dp)
                Text("anahtar", style = KelimeType.ui(18.sp), color = c.ink2, textAlign = TextAlign.Center)
            }
            Gap(32.dp)
            Text(WhatsNew.GERMAN_TITLE, style = KelimeType.ui(30.sp, FontWeight.Bold), color = c.ink, textAlign = TextAlign.Center)
            Gap(10.dp)
            Text(WhatsNew.GERMAN_TEXT, style = KelimeType.ui(16.sp), color = c.ink2, textAlign = TextAlign.Center)
            Gap(16.dp)
        }
        PrimaryButton(WhatsNew.GERMAN_LOOK, height = 54.dp) { close("look") { router.openGerman("whatsnew") } }
        Text(
            WhatsNew.GERMAN_LATER, style = KelimeType.ui(16.sp, FontWeight.Medium), color = c.ink, textAlign = TextAlign.Center,
            modifier = Modifier.fillMaxWidth().clickable(role = Role.Button) { close("later") }.padding(vertical = 14.dp),
        )
        Gap(8.dp)
    }
}
