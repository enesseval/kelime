package com.enesseval.kilitkelime.ui.language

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
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.core.model.LearningState
import com.enesseval.kilitkelime.core.learning.Extra
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import com.enesseval.kilitkelime.ui.LocalRouter
import com.enesseval.kilitkelime.ui.components.PrimaryButton
import com.enesseval.kilitkelime.ui.components.ThinProgressBar
import com.enesseval.kilitkelime.ui.components.TopBar
import com.enesseval.kilitkelime.ui.components.snowCard
import com.enesseval.kilitkelime.ui.loadData
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette

/** Bugün's way into a language's topics: how many words are learned over all of them. */
@Composable
fun TopicsRow(title: String, topics: List<Pair<Int, Int>>, onClick: () -> Unit) {
    val c = Palette.current
    val learned = topics.sumOf { it.first }
    val total = topics.sumOf { it.second }
    Column(
        Modifier.snowCard(18.dp, onTap = onClick).fillMaxWidth().clip(RoundedCornerShape(18.dp)).background(c.surface)
            .border(1.dp, c.line, RoundedCornerShape(18.dp)).clickable(role = Role.Button, onClick = onClick).padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text(title, style = KelimeType.english(24.sp), color = c.ink)
                Text("${topics.size} konu · $learned/$total kelime öğrenildi", style = KelimeType.ui(12.sp), color = c.ink2)
            }
            Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, null, tint = c.ink2)
        }
        ThinProgressBar(if (total == 0) 0.0 else learned.toDouble() / total)
    }
}

/** The topics in file order, each with its progress. */
@Composable
fun TopicList(code: String, topics: List<Pair<String, List<Extra.Item>>>) {
    val router = LocalRouter.current
    val c = Palette.current
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        for ((topic, words) in topics) {
            val learned = words.count { it.state == LearningState.LEARNED }
            Column(
                Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(c.surface).border(1.dp, c.line, RoundedCornerShape(16.dp))
                    .clickable(role = Role.Button) { router.openTopic(code, topic) }.padding(14.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(topic, style = KelimeType.ui(16.sp, FontWeight.SemiBold), color = c.ink, modifier = Modifier.weight(1f))
                    Text("$learned/${words.size}", style = KelimeType.ui(12.sp, FontWeight.SemiBold), color = c.ink2)
                }
                ThinProgressBar(learned.toDouble() / words.size)
            }
        }
    }
}

@Composable
fun TopicsScreen(code: String) {
    val c = Palette.current
    val page by loadData { db -> Extra.page(db, code) }
    Column(Modifier.fillMaxSize().background(c.background).statusBarsPadding()) {
        TopBar("Konular")
        val data = page ?: return@Column
        LazyColumn(contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp)) { item { TopicList(code, data.topics) } }
    }
}

/** One topic's words with "Çalış", a Quick Review round over them. Locked words as everywhere. */
@Composable
fun TopicScreen(code: String, topic: String) {
    val router = LocalRouter.current
    val c = Palette.current
    val page by loadData { db -> Extra.page(db, code) }
    Column(Modifier.fillMaxSize().background(c.background).statusBarsPadding()) {
        TopBar(topic)
        val words = page?.topics?.firstOrNull { it.first == topic }?.second ?: return@Column
        LazyColumn(contentPadding = PaddingValues(bottom = 32.dp)) {
            if (words.any { !it.locked }) item(key = "study") {
                Box(Modifier.padding(horizontal = 20.dp, vertical = 8.dp)) { PrimaryButton("Çalış") { router.startTopic(code, topic) } }
            }
            items(words, key = { it.card.id }) { word ->
                LanguageWordRow(word) { if (word.locked) router.showPaywall(PaywallTrigger.LANGUAGE) else router.openWord(word.card.id) }
            }
        }
    }
}
