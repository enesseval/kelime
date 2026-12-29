package com.enesseval.kilitkelime.ui.whatsnew

import com.enesseval.kilitkelime.core.learning.Learning
import com.enesseval.kilitkelime.core.model.Languages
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
import com.enesseval.kilitkelime.ui.Tab
import com.enesseval.kilitkelime.ui.loadData
import com.enesseval.kilitkelime.ui.components.Gap
import com.enesseval.kilitkelime.ui.components.PrimaryButton
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette

/**
 * "Almanca geldi" or "Yeni diller geldi" (docs/V1_5_PLAN.md §4, §9): one page, once, after the update to 1.5. The seen mark is written
 * as it opens. [preview] (Geliştirici) writes and sends nothing.
 */
@Composable
fun LanguagesWelcomeScreen(preview: Boolean) {
    val app = LocalApp.current
    val router = LocalRouter.current
    val c = Palette.current
    var closed by remember { mutableStateOf(false) }

    LaunchedEffect(Unit) {
        com.enesseval.kilitkelime.analytics.CrashLog.screen = "whatsnew"
        if (preview) return@LaunchedEffect
        app.model.languagesWelcomeShown = true
        app.model.read { db -> WhatsNew.markSeen(db) }
        Analytics.signal(Analytics.Signal.WHATSNEW_SHOWN, mapOf("version" to WhatsNew.LANGUAGES_VERSION))
    }

    fun close(action: String, then: () -> Unit = {}) {
        if (closed) return
        closed = true
        if (!preview) {
            Analytics.signal(Analytics.Signal.WHATSNEW_CLOSED, mapOf("version" to WhatsNew.LANGUAGES_VERSION, "action" to action))
        }
        router.back()
        then()
    }
    BackHandler { close("later") }

    // Written from what the build has; the preview on a build without any shows the registry's.
    val found by loadData(Unit) { db -> Learning.available(db).filter { it.code != Languages.EN } }
    val languages = found?.ifEmpty { Languages.extra } ?: return
    val page = WhatsNew.languagesPage(languages)
    val sample = languages.first().samples.firstOrNull()

    Column(Modifier.fillMaxSize().background(c.background).statusBarsPadding().navigationBarsPadding().padding(horizontal = 24.dp)) {
        Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState()), horizontalAlignment = Alignment.CenterHorizontally) {
            Gap(56.dp)
            if (sample != null) Column(
                Modifier.fillMaxWidth().clip(RoundedCornerShape(24.dp)).background(c.surface).border(1.dp, c.line, RoundedCornerShape(24.dp))
                    .padding(vertical = 36.dp, horizontal = 20.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                Text(
                    buildAnnotatedString {
                        if (sample.first.isNotEmpty()) {
                            withStyle(SpanStyle(color = c.accent)) { append(sample.first) }
                            append(" ")
                        }
                        append(sample.second)
                    },
                    style = KelimeType.english(40.sp), color = c.ink, textAlign = TextAlign.Center,
                )
                Gap(6.dp)
                Text(sample.third, style = KelimeType.ui(18.sp), color = c.ink2, textAlign = TextAlign.Center)
            }
            Gap(32.dp)
            Text(page.title, style = KelimeType.ui(30.sp, FontWeight.Bold), color = c.ink, textAlign = TextAlign.Center)
            Gap(10.dp)
            Text(page.text, style = KelimeType.ui(16.sp), color = c.ink2, textAlign = TextAlign.Center)
            Gap(16.dp)
        }
        PrimaryButton(page.button, height = 54.dp) {
            close("look") {
                val one = languages.singleOrNull()
                if (one != null) router.openLanguage(one.code, "whatsnew") else router.selectTab(Tab.PROFILE)
            }
        }
        Text(
            WhatsNew.LANGUAGES_LATER, style = KelimeType.ui(16.sp, FontWeight.Medium), color = c.ink, textAlign = TextAlign.Center,
            modifier = Modifier.fillMaxWidth().clickable(role = Role.Button) { close("later") }.padding(vertical = 14.dp),
        )
        Gap(8.dp)
    }
}
