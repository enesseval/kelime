package com.enesseval.kilitkelime.ui.whatsnew

import android.graphics.Paint
import android.graphics.RectF
import androidx.activity.compose.BackHandler
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.enesseval.kilitkelime.R
import com.enesseval.kilitkelime.analytics.Analytics
import com.enesseval.kilitkelime.core.garden.Garden
import com.enesseval.kilitkelime.core.garden.GardenLayout
import com.enesseval.kilitkelime.core.garden.GardenTheme
import com.enesseval.kilitkelime.core.garden.Plant
import com.enesseval.kilitkelime.core.garden.PlantStage
import com.enesseval.kilitkelime.core.model.WhatsNew
import com.enesseval.kilitkelime.ui.LocalApp
import com.enesseval.kilitkelime.ui.LocalRouter
import com.enesseval.kilitkelime.ui.components.Gap
import com.enesseval.kilitkelime.ui.components.PrimaryButton
import com.enesseval.kilitkelime.ui.components.rememberReduceMotion
import com.enesseval.kilitkelime.ui.garden.PlantArt
import com.enesseval.kilitkelime.ui.garden.colors
import com.enesseval.kilitkelime.ui.loadData
import com.enesseval.kilitkelime.ui.theme.KelimeType
import com.enesseval.kilitkelime.ui.theme.Palette
import kotlinx.coroutines.launch

/**
 * "Yenilikler" (docs/V1_4_PLAN.md §10): three full-screen pages shown once after the update to 1.4.0. The seen
 * mark is written as the screen opens, so leaving it half way never brings it back. [preview] (Geliştirici)
 * writes and sends nothing.
 */
@Composable
fun WhatsNewScreen(preview: Boolean) {
    val app = LocalApp.current
    val router = LocalRouter.current
    val c = Palette.current
    val scope = rememberCoroutineScope()
    val plants by loadData(Unit) { db -> Garden.plants(db, app.model.clock.today) }
    val pager = rememberPagerState { 3 }
    var closed by remember { androidx.compose.runtime.mutableStateOf(false) }

    LaunchedEffect(Unit) {
        com.enesseval.kilitkelime.analytics.CrashLog.screen = "whatsnew"
        if (preview) return@LaunchedEffect
        app.model.read { db -> WhatsNew.markSeen(db) }
        Analytics.signal(Analytics.Signal.WHATSNEW_SHOWN)
    }

    fun close(action: String, thenGarden: Boolean = false) {
        if (closed) return
        closed = true
        if (!preview) Analytics.signal(Analytics.Signal.WHATSNEW_CLOSED, mapOf("page" to "${pager.currentPage + 1}", "action" to action))
        router.back()
        if (thenGarden) router.openGarden()
    }
    BackHandler { close("skip") }

    val list = plants ?: return Box(Modifier.fillMaxSize().background(c.background))
    val (firstTitle, firstBody) = WhatsNew.firstPage(list.size)
    val titles = listOf(firstTitle, "Susayan bitkini sula", "Oyunlar da yenilendi")
    val bodies = listOf(
        firstBody,
        "Tekrar zamanı gelen kelime susar. Kısa bir Hızlı Tekrar onu canlandırır; doğru bildikçe tohumdan meyveli ağaca büyür.",
        "Kelime Avı'nda kelimeler artık çapraz da saklanıyor, ipucu harf harf açılıyor. Bulmaca ve oyunlarda aynı kelimeler daha az tekrar ediyor.",
    )
    val height = LocalConfiguration.current.screenHeightDp
    // Nearly half the screen for the picture; less on a short screen so that the text keeps room.
    val visualHeight = (height * 0.44f).coerceIn(180f, 420f).dp

    Column(Modifier.fillMaxSize().background(c.background).statusBarsPadding().navigationBarsPadding()) {
        Box(Modifier.fillMaxWidth().height(44.dp)) {
            if (pager.currentPage < 2) {
                Text(
                    "Geç", style = KelimeType.ui(16.sp, FontWeight.Medium), color = c.ink2,
                    modifier = Modifier.align(Alignment.CenterEnd).clickable { close("skip") }.padding(horizontal = 20.dp, vertical = 10.dp),
                )
            }
        }
        HorizontalPager(pager, Modifier.weight(1f)) { page ->
            Column(Modifier.fillMaxSize()) {
                Box(Modifier.fillMaxWidth().height(visualHeight).padding(horizontal = 20.dp).clip(RoundedCornerShape(20.dp)).clearAndSetSemantics {}) {
                    val active = pager.currentPage == page
                    when (page) {
                        0 -> GardenPage(list, active)
                        1 -> WaterPage(active)
                        else -> HuntPage(active)
                    }
                }
                Column(Modifier.weight(1f).verticalScroll(rememberScrollState()).padding(horizontal = 20.dp, vertical = 16.dp)) {
                    Text(titles[page], style = KelimeType.ui(28.sp, FontWeight.Bold), color = c.ink)
                    Gap(8.dp)
                    Text(bodies[page], style = KelimeType.ui(15.sp), color = c.ink2)
                }
            }
        }
        Row(Modifier.fillMaxWidth().padding(bottom = 12.dp), horizontalArrangement = Arrangement.Center) {
            repeat(3) { i ->
                Box(Modifier.padding(horizontal = 4.dp).size(8.dp).clip(CircleShape).background(if (i == pager.currentPage) c.accent else c.line))
            }
        }
        Box(Modifier.padding(horizontal = 20.dp).padding(bottom = 16.dp)) {
            if (pager.currentPage < 2) PrimaryButton("Devam", height = 54.dp) { scope.launch { pager.animateScrollToPage(pager.currentPage + 1) } }
            else PrimaryButton("Bahçeme git", height = 54.dp) { close("garden", thenGarden = true) }
        }
    }
}

/** The day ground with the garden's own picture; the plants stand on [baseline] (a share of the height). */
private fun DrawScope.ground(context: android.content.Context): Float {
    val colors = GardenTheme.DAY.colors()
    val width = size.width
    val top = size.height * 0.36f - GardenLayout.horizon(width)
    drawRect(androidx.compose.ui.graphics.Color(colors.ground))
    drawIntoNative { canvas ->
        canvas.drawBitmap(PlantArt.bitmap(context, colors.background), null, RectF(0f, top, width, top + GardenLayout.backgroundHeight(width)), Paint(Paint.FILTER_BITMAP_FLAG))
    }
    return size.height * 0.84f
}

private fun DrawScope.drawIntoNative(block: (android.graphics.Canvas) -> Unit) = drawIntoCanvas { block(it.nativeCanvas) }

/** Seconds since the page became the visible one; the final frame at once when motion is reduced. */
@Composable
private fun rememberClock(active: Boolean, seconds: Float): Float {
    val reduce = rememberReduceMotion()
    var t by remember { mutableFloatStateOf(if (reduce) seconds else 0f) }
    LaunchedEffect(active, reduce) {
        if (reduce) { t = seconds; return@LaunchedEffect }
        if (!active) { t = 0f; return@LaunchedEffect }
        val a = Animatable(0f)
        a.animateTo(seconds, tween((seconds * 1000).toInt(), easing = LinearEasing)) { t = value }
    }
    return t
}

/** Page 1: the learner's own five plants grow from the soil, 0.12 s apart. */
@Composable
private fun GardenPage(plants: List<Plant>, active: Boolean) {
    val context = LocalContext.current
    val t = rememberClock(active, 0.12f * 4 + 0.5f)
    val pictures = if (plants.isEmpty()) {
        listOf(R.drawable.garden_plant_2, R.drawable.garden_plant_4, R.drawable.garden_plant_6).map { PlantArt.bitmap(context, it) }
    } else {
        Garden.preview(plants.map { it.copy(thirsty = false) }).map { PlantArt.picture(context, it.copy(thirsty = false)) }
    }
    val shadow = GardenTheme.DAY.colors().shadow
    Canvas(Modifier.fillMaxSize()) {
        val baseline = ground(context)
        val slot = size.width / maxOf(pictures.size, 4)
        // One scale for all of them, so that the stages keep their sizes (438 is the widest picture, 550 the tallest).
        val scale = minOf(slot * 0.95f / 438f, (baseline - 12.dp.toPx()) / 550f)
        val start = (size.width - pictures.size * slot) / 2f
        drawIntoNative { canvas ->
            pictures.forEachIndexed { i, picture ->
                val p = ((t - 0.12f * i) / 0.5f).coerceIn(0f, 1f)
                val grown = 1f - (1f - p) * (1f - p)
                if (grown > 0f) PlantArt.draw(
                    canvas, picture, false, start + (i + 0.5f) * slot, baseline,
                    picture.width * scale * grown, picture.height * scale * grown, GardenLayout.FILE_CELL * scale * grown, false, shadow,
                )
            }
        }
    }
}

/** Page 2: a thirsty tree and a drop; after 0.8 s the drop falls and the tree comes back to life. */
@Composable
private fun WaterPage(active: Boolean) {
    val context = LocalContext.current
    val t = rememberClock(active, 2.0f)
    val dry = PlantArt.bitmap(context, R.drawable.garden_plant_5_thirsty)
    val alive = PlantArt.bitmap(context, R.drawable.garden_plant_5)
    val shadow = GardenTheme.DAY.colors().shadow
    Canvas(Modifier.fillMaxSize()) {
        val baseline = ground(context)
        val scale = minOf(size.width * 0.62f / 438f, (baseline - 16.dp.toPx()) / 550f)
        val cx = size.width / 2
        val w = dry.width * scale
        val h = dry.height * scale
        val cell = GardenLayout.FILE_CELL * scale
        val fall = ((t - 0.8f) / 0.45f).coerceIn(0f, 1f)
        val revive = ((t - 1.25f) / 0.5f).coerceIn(0f, 1f)
        drawIntoNative { canvas ->
            val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
            if (revive < 1f) {
                // Still thirsty: the attached drop only until it starts to fall.
                canvas.saveLayerAlpha(null, ((1f - revive) * 255).toInt())
                PlantArt.draw(canvas, dry, fall == 0f, cx, baseline, w, h, cell, false, shadow)
                canvas.restore()
            }
            if (revive > 0f) {
                canvas.saveLayerAlpha(null, (revive * 255).toInt())
                PlantArt.draw(canvas, alive, false, cx, baseline, alive.width * scale, alive.height * scale, cell, false, shadow)
                canvas.restore()
            }
            if (fall in 0.001f..0.999f) {
                val x = cx + w * 0.36f
                val from = baseline - h
                val to = baseline - h * 0.55f
                PlantArt.drop(canvas, paint, x - (x - cx) * fall * 0.6f, from + (to - from) * fall * fall, cell * 0.20f)
            }
        }
    }
}

private val huntLetters = listOf(
    "GKTLOV", "MABESY", "UIRFNP", "WJQDHC", "XZOUEB", "LTVYIN",
)

/** Page 3: a small Kelime Avı grid; a green band is drawn over GARDEN, found diagonally. */
@Composable
private fun HuntPage(active: Boolean) {
    val c = Palette.current
    val t = rememberClock(active, 1.6f)
    val band = ((t - 0.6f) / 0.8f).coerceIn(0f, 1f)
    Box(Modifier.fillMaxSize().background(c.surface2), contentAlignment = Alignment.Center) {
        BoxWithConstraints(Modifier.padding(16.dp).widthIn(max = 300.dp).aspectRatio(1f)) {
            val cell = maxWidth / 6
            Box(Modifier.fillMaxSize().clip(RoundedCornerShape(20.dp)).background(c.surface).border(1.dp, c.line, RoundedCornerShape(20.dp)))
            Canvas(Modifier.fillMaxSize().padding(8.dp)) {
                val step = size.width / 6
                fun center(i: Int) = Offset((i + 0.5f) * step, (i + 0.5f) * step)
                val end = center(0) + (center(5) - center(0)) * band
                if (band > 0f) drawLine(c.green.copy(alpha = 0.32f), center(0), end, strokeWidth = step * 0.8f, cap = StrokeCap.Round)
            }
            Column(Modifier.fillMaxSize().padding(8.dp)) {
                for (r in 0 until 6) {
                    Row(Modifier.weight(1f)) {
                        for (col in 0 until 6) {
                            // The diagonal spells GARDEN: row r, column r.
                            val letter = if (r == col) "GARDEN"[r] else huntLetters[r][col]
                            val covered = r == col && band >= (r + 0.5f) / 6f
                            Box(Modifier.weight(1f).fillMaxSize(), contentAlignment = Alignment.Center) {
                                Text(
                                    letter.toString(), style = KelimeType.ui(19.sp, if (covered) FontWeight.Bold else FontWeight.Medium),
                                    color = if (covered) c.greenInk else c.ink, textAlign = TextAlign.Center,
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}
