package com.enesseval.kilitkelime.ui.garden

import android.app.Activity
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBars
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.WaterDrop
import androidx.compose.material.icons.outlined.IosShare
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.layout.layout
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.view.WindowCompat
import com.enesseval.kilitkelime.R
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.model.LockFlower
import com.enesseval.kilitkelime.core.garden.Garden
import com.enesseval.kilitkelime.core.garden.GardenLayout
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
import kotlin.math.roundToInt

/** Bugün's "Bahçen" card: the counts and five plants on a strip of day-time grass. */
@Composable
fun GardenCard(plants: List<Plant>, onClick: () -> Unit, modifier: Modifier = Modifier) {
    val c = Palette.current
    SurfaceCard(modifier, onClick = onClick) {
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text("Bahçen", style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = c.ink)
            if (plants.isEmpty()) {
                Text("İlk tohumun için bir kelime çalış.", style = KelimeType.ui(13.sp), color = c.ink2)
            } else {
                Text(Garden.countLine(plants), style = KelimeType.ui(13.sp), color = c.ink2)
                PlantStrip(Garden.preview(plants))
            }
        }
    }
}

/** One scale for all five, so that the stages keep their sizes; the theme does not touch it. */
@Composable
private fun PlantStrip(plants: List<Plant>) {
    val context = LocalContext.current
    val colors = GardenTheme.DAY.colors()
    Canvas(Modifier.fillMaxWidth().height(76.dp).clip(RoundedCornerShape(14.dp)).background(Color(colors.ground))) {
        val slot = size.width / GardenLayout.COLUMNS
        val baseline = size.height - 8.dp.toPx()
        // 550 is the tallest picture, 438 the widest.
        val scale = minOf((baseline - 6.dp.toPx()) / 550f, slot / 438f)
        drawIntoCanvas { canvas ->
            plants.forEachIndexed { i, plant ->
                val picture = PlantArt.picture(context, plant)
                PlantArt.draw(
                    canvas.nativeCanvas, picture, plant.thirsty, (i + 0.5f) * slot, baseline,
                    picture.width * scale, picture.height * scale, GardenLayout.FILE_CELL * scale, false, colors.shadow,
                )
            }
        }
    }
}

/**
 * The garden (docs/V1_4_PLAN.md §5): the theme's picture from the very top of the screen and its flat
 * ground to the very bottom, with the top bar, the plants and "Sula" on it.
 */
@Composable
fun GardenScreen() {
    val app = LocalApp.current
    val router = LocalRouter.current
    val context = LocalContext.current
    val density = LocalDensity.current
    val c = Palette.current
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
    val state = rememberLazyListState()
    val lock by app.model.prefs.flow.collectAsState(initial = null)
    val flower = lock?.lockFlower == true
    val (plants, theme) = data ?: run {
        Column(Modifier.fillMaxSize().background(c.background).statusBarsPadding()) { TopBar("Bahçen") }
        return
    }
    val colors = theme.colors()
    val ink = Color(colors.ink)
    val background = remember(theme) { PlantArt.bitmap(context, colors.background).asImageBitmap() }
    SystemBarIcons(dark = theme != GardenTheme.NIGHT)

    BoxWithConstraints(Modifier.fillMaxSize().background(Color(colors.ground)).clipToBounds()) {
        val width = constraints.maxWidth.toFloat()
        val rowHeight = GardenLayout.cell(width).roundToInt()
        // The list starts under the top bar and scrolls behind it; a row's base line is its bottom edge.
        val barHeight = WindowInsets.statusBars.getTop(density) + with(density) { 52.dp.roundToPx() }
        val headerHeight = (GardenLayout.firstBaseline(width) - rowHeight - barHeight).roundToInt().coerceAtLeast(0)

        // The picture scrolls with the list: every item has a known height, so its place follows.
        Box(
            Modifier.fillMaxSize().drawBehind {
                val index = state.firstVisibleItemIndex
                val scrolled = state.firstVisibleItemScrollOffset + if (index == 0) 0 else headerHeight + (index - 1) * rowHeight
                drawImage(
                    background,
                    dstOffset = IntOffset(0, -scrolled),
                    dstSize = IntSize(width.roundToInt(), GardenLayout.backgroundHeight(width).roundToInt()),
                )
            },
        )
        val scrolled by remember { derivedStateOf { state.firstVisibleItemIndex > 0 || state.firstVisibleItemScrollOffset > 0 } }
        val barDp = with(density) { barHeight.toDp() }
        Column(Modifier.fillMaxSize().navigationBarsPadding()) {
            Box(Modifier.weight(1f).fillMaxWidth()) {
                if (plants.isEmpty() && !flower) {
                    Column(
                        Modifier.fillMaxSize().padding(24.dp), horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(16.dp, Alignment.CenterVertically),
                    ) {
                        Text("İlk tohumun için bir kelime çalış.", style = KelimeType.ui(17.sp, FontWeight.SemiBold), color = ink, textAlign = TextAlign.Center)
                        PrimaryButton("Hızlı Tekrar", height = 52.dp) { router.startQuickReview() }
                    }
                } else {
                    GardenField(plants, flower, theme, pro, state, width, headerHeight, barDp, Modifier.fillMaxSize())
                    // Only once something has scrolled up: at the top the sky stays clear.
                    if (scrolled) {
                        val ground = Color(colors.ground)
                        Box(Modifier.fillMaxWidth().height(barDp).background(Brush.verticalGradient(0f to ground, 0.55f to ground, 1f to ground.copy(alpha = 0f))))
                    }
                }
                Box(Modifier.statusBarsPadding()) {
                    TopBar("Bahçen", tint = ink) {
                        if (plants.isNotEmpty()) {
                            IconButton(onClick = { GardenShare.share(context, plants, flower, theme) }) {
                                Icon(Icons.Outlined.IosShare, contentDescription = "Bahçeni paylaş", tint = ink)
                            }
                        }
                    }
                }
            }
            if (plants.isNotEmpty()) {
                Box(Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 10.dp)) {
                    val thirsty = plants.count { it.thirsty }
                    if (thirsty > 0) {
                        WaterButton(thirsty) { router.startWatering() }
                    } else {
                        Text("Bugün hepsi sulandı.", style = KelimeType.ui(15.sp, FontWeight.SemiBold), color = ink, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth().padding(vertical = 14.dp))
                    }
                }
            } else if (flower) {
                // Only the Kilit çiçeği so far: the way to the first plant stays.
                Column(
                    Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 10.dp), horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(10.dp),
                ) {
                    Text("İlk tohumun için bir kelime çalış.", style = KelimeType.ui(15.sp, FontWeight.SemiBold), color = ink, textAlign = TextAlign.Center)
                    PrimaryButton("Hızlı Tekrar", height = 52.dp) { router.startQuickReview() }
                }
            }
        }
    }
}

/** The primary button as it is in the light theme, whatever the system's: the garden has its own colours. */
@Composable
private fun WaterButton(thirsty: Int, onClick: () -> Unit) {
    Row(
        Modifier.fillMaxWidth().heightIn(min = 52.dp).clip(RoundedCornerShape(14.dp)).background(Color(0xFF335AA6))
            .clickable(role = Role.Button, onClick = onClick).padding(horizontal = 16.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Icon(Icons.Filled.WaterDrop, contentDescription = null, tint = Color.White, modifier = Modifier.size(20.dp))
        Text("Sula ($thirsty)", style = KelimeType.ui(16.sp, FontWeight.SemiBold), color = Color.White)
    }
}

/** Status and navigation bar icons that can be read on the theme; put back on leaving. */
@Composable
private fun SystemBarIcons(dark: Boolean) {
    val view = LocalView.current
    DisposableEffect(dark) {
        val window = (view.context as? Activity)?.window
        val controller = window?.let { WindowCompat.getInsetsController(it, view) }
        val status = controller?.isAppearanceLightStatusBars
        val navigation = controller?.isAppearanceLightNavigationBars
        controller?.isAppearanceLightStatusBars = dark
        controller?.isAppearanceLightNavigationBars = dark
        onDispose {
            if (status != null) controller.isAppearanceLightStatusBars = status
            if (navigation != null) controller.isAppearanceLightNavigationBars = navigation
        }
    }
}

/** One item per row of plants. */
@Composable
private fun GardenField(
    plants: List<Plant>, flower: Boolean, theme: GardenTheme, pro: Boolean, state: LazyListState, width: Float, headerHeight: Int, top: Dp, modifier: Modifier,
) {
    val context = LocalContext.current
    val router = LocalRouter.current
    val density = LocalDensity.current
    val colors = theme.colors()
    val cell = GardenLayout.cell(width)
    val rowHeight = cell.roundToInt()
    val spots = remember(plants, flower, width) {
        GardenLayout.slots(plants, flower).mapIndexed { i, plant -> plant to GardenLayout.spot(plant?.cardID ?: LockFlower.ID, i, width) }
    }
    val rows = remember(spots) { spots.chunked(GardenLayout.COLUMNS).map { row -> row.sortedBy { it.second.dy } } }

    LazyColumn(modifier, state = state, contentPadding = PaddingValues(top = top)) {
        item { Box(Modifier.fillMaxWidth().height(with(density) { headerHeight.toDp() })) { GardenHeader(plants, theme, pro) } }
        items(rows.size) { r ->
            Box(Modifier.fillMaxWidth().height(with(density) { rowHeight.toDp() })) {
                for ((plant, spot) in rows[r]) {
                    val picture = if (plant != null) PlantArt.picture(context, plant) else PlantArt.bitmap(context, R.drawable.garden_plant_lock)
                    val thirsty = plant?.thirsty == true
                    val flipped = plant != null && spot.flipped
                    val scale = cell / GardenLayout.FILE_CELL * spot.scale
                    val w = picture.width * scale
                    val h = picture.height * scale
                    Box(
                        Modifier
                            .layout { measurable, _ ->
                                val placed = measurable.measure(Constraints.fixed(w.roundToInt(), h.roundToInt()))
                                layout(0, 0) { placed.place((spot.centerX - w / 2).roundToInt(), (rowHeight + spot.dy - h).roundToInt()) }
                            }
                            .clickable(interactionSource = null, indication = null) { if (plant != null) router.openWord(plant.cardID) else router.toast = LockFlower.TOAST }
                            .semantics { contentDescription = plant?.let { "${it.word}, ${it.stage.label}" + if (it.thirsty) ", susamış" else "" } ?: LockFlower.TOAST }
                            .drawBehind {
                                drawIntoCanvas {
                                    PlantArt.draw(it.nativeCanvas, picture, thirsty, size.width / 2, size.height, w, h, cell, flipped, colors.shadow)
                                }
                            },
                    )
                }
            }
        }
        item { Box(Modifier.height(24.dp)) }
    }
}

/** Straight on the sky: no box behind it. */
@Composable
private fun GardenHeader(plants: List<Plant>, theme: GardenTheme, pro: Boolean) {
    val app = LocalApp.current
    val router = LocalRouter.current
    val context = LocalContext.current
    val haptics = com.enesseval.kilitkelime.ui.components.rememberHaptics()
    val scope = rememberCoroutineScope()
    val ink = Color(theme.colors().ink)
    Column(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 8.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Text(Garden.countLine(plants), style = KelimeType.english(26.sp), color = ink)
        val counts = plants.groupingBy { it.stage }.eachCount()
        Text(
            PlantStage.entries.mapNotNull { stage -> counts[stage]?.let { "${stage.label} $it" } }.joinToString(" · "),
            style = KelimeType.ui(13.sp), color = ink,
        )
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            for (option in GardenTheme.entries) {
                val selected = option == theme
                val preview = remember(option) { PlantArt.bitmap(context, option.colors().background).asImageBitmap() }
                Column(
                    Modifier.clip(RoundedCornerShape(10.dp)).clickable {
                        if (option.pro && !pro) router.showPaywall(PaywallTrigger.GARDEN)
                        else scope.launch { haptics.select(); app.model.write("garden-theme") { db -> Settings.set(db, SettingKey.GARDEN_THEME, option.raw) } }
                    },
                    horizontalAlignment = Alignment.CenterHorizontally,
                ) {
                    val shape = RoundedCornerShape(10.dp)
                    Canvas(
                        Modifier.size(48.dp, 44.dp).clip(shape)
                            .border(if (selected) 2.dp else 1.dp, ink.copy(alpha = if (selected) 1f else 0.25f), shape),
                    ) {
                        // The upper half of the background.
                        drawImage(preview, srcSize = IntSize(preview.width, preview.height / 2), dstSize = IntSize(size.width.roundToInt(), size.height.roundToInt()))
                    }
                    Text(
                        if (option.pro && !pro) "${option.label} · Pro" else option.label,
                        style = KelimeType.ui(11.sp, if (selected) FontWeight.Bold else FontWeight.Medium), color = ink,
                    )
                }
            }
        }
    }
}
