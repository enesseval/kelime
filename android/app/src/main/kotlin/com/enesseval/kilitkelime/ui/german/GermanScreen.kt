package com.enesseval.kilitkelime.ui.german

import com.enesseval.kilitkelime.core.learning.Learning
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.learning.German
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.ui.LocalApp
import com.enesseval.kilitkelime.ui.LocalRouter
import com.enesseval.kilitkelime.ui.components.Kicker
import com.enesseval.kilitkelime.ui.components.PrimaryButton
import com.enesseval.kilitkelime.ui.components.StateChip
import com.enesseval.kilitkelime.ui.components.TopBar
import com.enesseval.kilitkelime.ui.components.snowCard
import com.enesseval.kilitkelime.ui.loadData
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette
import com.enesseval.kilitkelime.ui.word.wordText
import kotlinx.coroutines.launch
import java.time.LocalDate

private val newUntil: LocalDate = LocalDate.of(2027, 2, 28)

/** Kelimelerim's row over the exam decks; absent in a build without German words. */
@Composable
fun GermanRow(count: Int, today: LocalDate) {
    val router = LocalRouter.current
    val c = Palette.current
    Row(
        Modifier.snowCard(18.dp, onTap = { router.openGerman("words") }).fillMaxWidth().clip(RoundedCornerShape(18.dp))
            .background(c.surface).border(1.dp, c.line, RoundedCornerShape(18.dp))
            .clickable(role = Role.Button) { router.openGerman("words") }.padding(14.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text("Almanca", style = KelimeType.english(24.sp), color = c.ink)
            Text("A1 ve A2 · $count kelime", style = KelimeType.ui(12.sp), color = c.ink2)
        }
        if (today <= newUntil) {
            Text(
                "Yeni", style = KelimeType.ui(12.sp, FontWeight.SemiBold), color = c.accent,
                modifier = Modifier.clip(RoundedCornerShape(8.dp)).background(c.accentSoft).padding(horizontal = 8.dp, vertical = 4.dp),
            )
        }
        Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, null, tint = c.ink2)
    }
}

/** The whole list by topic, with the widget switch (docs/V1_5_PLAN.md §4). */
@Composable
fun GermanScreen() {
    val app = LocalApp.current
    val router = LocalRouter.current
    val c = Palette.current
    val scope = rememberCoroutineScope()
    val page by loadData { db -> German.page(db) }
    val limit by loadData { db -> German.limitCard(db) ?: 0 }
    var asking by rememberSaveable { mutableStateOf(false) }

    fun setEnabled(on: Boolean, onlyGerman: Boolean = false) {
        scope.launch {
            val (before, after) = app.model.writeAndRequeue("german-$on", keepCurrent = false) { db ->
                val before = Learning.language(db)
                German.setEnabled(on, db, onlyGerman)
                before to Learning.language(db)
            }
            if (before != after) Analytics.signal(Analytics.Signal.LANGUAGE_CHANGED, mapOf("to" to after.raw))
            if (on) Analytics.signal(Analytics.Signal.GERMAN_ENABLED, mapOf("mode" to if (onlyGerman) "only" else "both"))
            else Analytics.signal(Analytics.Signal.GERMAN_DISABLED)
        }
    }

    Column(Modifier.fillMaxSize().background(c.background).statusBarsPadding()) {
        TopBar("Almanca")
        val data = page ?: return@Column
        val rest = limit ?: 0
        LazyColumn(contentPadding = PaddingValues(bottom = 32.dp)) {
            item(key = "switch") {
                Row(Modifier.fillMaxWidth().heightIn(min = 52.dp).padding(horizontal = 20.dp), verticalAlignment = Alignment.CenterVertically) {
                    Text("Widget'ımda göster", style = KelimeType.ui(16.sp, FontWeight.Medium), color = c.ink, modifier = Modifier.weight(1f))
                    Switch(
                        data.enabled,
                        { on ->
                            if (!on) setEnabled(false)
                            else scope.launch { if (app.model.read { db -> German.shouldAsk(db) }) asking = true else setEnabled(true) }
                        },
                        colors = SwitchDefaults.colors(checkedTrackColor = c.green, checkedThumbColor = Color.White, uncheckedTrackColor = c.surface2, uncheckedBorderColor = c.line),
                    )
                }
            }
            if (rest > 0) item(key = "limit") {
                LaunchedEffect(Unit) {
                    val first = app.model.write("german-limit-seen") { db ->
                        !Settings.bool(db, SettingKey.GERMAN_LIMIT_SHOWN).also { Settings.setBool(db, SettingKey.GERMAN_LIMIT_SHOWN, true) }
                    }
                    if (first) Analytics.signal(Analytics.Signal.GERMAN_LIMIT_CARD)
                }
                Box(Modifier.padding(horizontal = 20.dp, vertical = 8.dp).fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(c.accentSoft)) {
                    Column(Modifier.fillMaxWidth().padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        Text("İlk 100 kelime tamam", style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink, modifier = Modifier.padding(end = 32.dp))
                        Text("Kalan $rest kelime Pro'da.", style = KelimeType.ui(14.sp), color = c.ink2)
                        PrimaryButton("Pro'ya bak", height = 44.dp) { router.showPaywall(PaywallTrigger.GERMAN) }
                    }
                    IconButton(
                        onClick = { scope.launch { app.model.write("german-limit-close") { db -> German.dismissLimitCard(db) } } },
                        modifier = Modifier.align(Alignment.TopEnd).size(40.dp),
                    ) { Icon(Icons.Default.Close, contentDescription = "Kapat", tint = c.ink2) }
                }
            }
            for ((topic, words) in data.topics) {
                item(key = "topic-$topic") {
                    Box(Modifier.padding(horizontal = 20.dp).padding(top = 20.dp, bottom = 6.dp)) { Kicker(topic) }
                }
                items(words, key = { it.card.id }) { word ->
                    GermanWordRow(word) {
                        if (word.locked) router.showPaywall(PaywallTrigger.GERMAN) else router.openWord(word.card.id)
                    }
                }
            }
        }
    }

    if (asking) {
        AlertDialog(
            onDismissRequest = { asking = false }, containerColor = c.surface,
            title = { Text("İngilizce de kalsın mı?", style = KelimeType.ui(18.sp, FontWeight.SemiBold), color = c.ink) },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    PrimaryButton("İkisi birlikte") { asking = false; setEnabled(true) }
                    Text(
                        "Yalnız Almanca", style = KelimeType.ui(16.sp, FontWeight.SemiBold), color = c.accent,
                        textAlign = androidx.compose.ui.text.style.TextAlign.Center,
                        modifier = Modifier.fillMaxWidth().clickable(role = Role.Button) { asking = false; setEnabled(true, onlyGerman = true) }.padding(vertical = 14.dp),
                    )
                }
            },
            confirmButton = {},
        )
    }
}

/** The word with its article; the meaning under it, or a lock for a word behind Pro. */
@Composable
internal fun GermanWordRow(item: German.Item, onClick: () -> Unit) {
    val c = Palette.current
    Column(Modifier.fillMaxWidth().clickable(onClick = onClick)) {
        Row(
            Modifier.fillMaxWidth().heightIn(min = 60.dp).padding(horizontal = 20.dp, vertical = 6.dp),
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                Text(wordText(item.card), style = KelimeType.english(21.sp), color = c.ink)
                if (!item.locked) Text(item.card.meaning, style = KelimeType.ui(14.sp), color = c.ink2)
            }
            if (item.locked) Icon(Icons.Default.Lock, contentDescription = "Pro", tint = c.ink2, modifier = Modifier.size(18.dp))
            else StateChip(item.state)
        }
        Box(Modifier.padding(start = 20.dp).fillMaxWidth().height(1.dp).background(c.line))
    }
}
