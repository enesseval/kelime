package com.enesseval.kilitkelime.ui.garden

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.GridItemSpan
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.garden.Garden
import com.enesseval.kilitkelime.core.garden.GardenTheme
import com.enesseval.kilitkelime.core.garden.Plant
import com.enesseval.kilitkelime.core.garden.PlantStage
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import com.enesseval.kilitkelime.core.model.SettingKey
import com.enesseval.kilitkelime.core.model.Settings
import com.enesseval.kilitkelime.ui.LocalApp
import com.enesseval.kilitkelime.ui.LocalRouter
import com.enesseval.kilitkelime.ui.components.PrimaryButton
import com.enesseval.kilitkelime.ui.components.SurfaceCard
import com.enesseval.kilitkelime.ui.components.TopBar
import com.enesseval.kilitkelime.ui.loadData
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette
import kotlinx.coroutines.launch

@Composable
fun PlantView(plant: Plant, soil: Int, modifier: Modifier = Modifier) {
    Canvas(modifier) { drawIntoCanvas { PlantArt.draw(it.nativeCanvas, plant, 0f, 0f, size.minDimension, soil) } }
}

/** Bugün's "Bahçen" card: the counts and the five biggest plants. */
@Composable
fun GardenCard(plants: List<Plant>, onClick: () -> Unit) {
    val c = Palette.current
    SurfaceCard(onClick = onClick) {
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text("Bahçen", style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink)
            if (plants.isEmpty()) {
                Text("İlk tohumun için bir kelime çalış.", style = KelimeType.ui(13.sp), color = c.ink2)
            } else {
                Text(Garden.countLine(plants), style = KelimeType.ui(13.sp), color = c.ink2)
                val soil = GardenTheme.DAY.colors().soil
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    for (plant in Garden.biggest(plants)) PlantView(plant, soil, Modifier.size(46.dp))
                }
            }
        }
    }
}

/** The garden (docs/V1_4_PLAN.md §5): counts, themes, five columns of plants, "Sula". */
@Composable
fun GardenScreen() {
    val app = LocalApp.current
    val router = LocalRouter.current
    val context = LocalContext.current
    val c = Palette.current
    val scope = rememberCoroutineScope()
    val pro by app.model.isPro.collectAsState()
    val data by loadData(pro) { db ->
        Garden.plants(db, app.model.clock.today) to GardenTheme.effective(Settings.string(db, SettingKey.GARDEN_THEME), pro)
    }
    // Once per visit, not again when coming back from a word or a round.
    val counted = rememberSaveable { booleanArrayOf(false) }
    LaunchedEffect(Unit) {
        if (!counted[0]) Analytics.signal(Analytics.Signal.GARDEN_OPENED)
        counted[0] = true
    }

    Column(Modifier.fillMaxSize().background(c.background).statusBarsPadding().navigationBarsPadding()) {
        TopBar("Bahçen")
        val (plants, theme) = data ?: return@Column
        if (plants.isEmpty()) {
            Column(
                Modifier.fillMaxSize().padding(24.dp), horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(16.dp, Alignment.CenterVertically),
            ) {
                Text("İlk tohumun için bir kelime çalış.", style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink, textAlign = TextAlign.Center)
                PrimaryButton("Hızlı Tekrar", height = 52.dp) { router.startQuickReview() }
            }
            return@Column
        }
        val colors = theme.colors()
        val ink = Color(colors.ink)
        val ink2 = Color(colors.ink2)
        LazyVerticalGrid(
            GridCells.Fixed(5),
            Modifier.weight(1f).fillMaxWidth().background(Brush.verticalGradient(listOf(Color(colors.skyTop), Color(colors.skyBottom), Color(colors.ground))))
                .padding(horizontal = 12.dp),
        ) {
            item(span = { GridItemSpan(maxLineSpan) }) {
                Column(Modifier.fillMaxWidth().padding(vertical = 14.dp, horizontal = 4.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text(Garden.countLine(plants), style = KelimeType.english(28.sp), color = ink)
                    val counts = plants.groupingBy { it.stage }.eachCount()
                    Text(
                        PlantStage.entries.mapNotNull { stage -> counts[stage]?.let { "${stage.label} $it" } }.joinToString(" · "),
                        style = KelimeType.ui(13.sp), color = ink2,
                    )
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        for (option in GardenTheme.entries) {
                            val selected = option == theme
                            Box(
                                Modifier.heightIn(min = 36.dp).clip(CircleShape).background(ink.copy(alpha = if (selected) 0.18f else 0.06f))
                                    .clickable {
                                        if (option.pro && !pro) router.showPaywall(PaywallTrigger.GARDEN)
                                        else scope.launch { app.model.write("garden-theme") { db -> Settings.set(db, SettingKey.GARDEN_THEME, option.raw) } }
                                    }.padding(horizontal = 14.dp),
                                contentAlignment = Alignment.Center,
                            ) {
                                Text(
                                    if (option.pro && !pro) "${option.label} · Pro" else option.label,
                                    style = KelimeType.ui(13.sp, if (selected) FontWeight.Bold else FontWeight.Medium), color = ink,
                                )
                            }
                        }
                    }
                }
            }
            items(plants, key = { it.cardID }) { plant ->
                PlantView(
                    plant, colors.soil,
                    Modifier.fillMaxWidth().aspectRatio(1f).clip(RoundedCornerShape(12.dp)).clickable { router.openWord(plant.cardID) }
                        .semantics { contentDescription = "${plant.word}, ${plant.stage.label}" + if (plant.thirsty) ", susamış" else "" },
                )
            }
        }
        Column(Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 10.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            val thirsty = plants.count { it.thirsty }
            if (thirsty > 0) {
                PrimaryButton("Sula ($thirsty)", height = 52.dp) { router.startWatering() }
            } else {
                Text("Bugün hepsi sulandı.", style = KelimeType.ui(15.sp, FontWeight.SemiBold), color = c.greenInk, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth().padding(vertical = 14.dp))
            }
            Box(Modifier.fillMaxWidth().heightIn(min = 44.dp).clickable { GardenShare.share(context, plants, theme) }, contentAlignment = Alignment.Center) {
                Text("Bahçeni paylaş", style = KelimeType.ui(15.sp, FontWeight.SemiBold), color = c.accent)
            }
        }
    }
}
