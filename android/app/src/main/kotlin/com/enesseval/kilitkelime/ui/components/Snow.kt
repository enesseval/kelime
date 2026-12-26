package com.enesseval.kilitkelime.ui.components

import androidx.compose.foundation.layout.padding
import androidx.compose.ui.layout.layout
import androidx.compose.ui.unit.offset
import kotlin.math.sqrt
import android.os.SystemClock
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.currentCompositeKeyHash
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameMillis
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithCache
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Canvas
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.CanvasDrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import com.enesseval.kilitkelime.core.model.SnowSweep
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.sin
import kotlinx.coroutines.delay

/** A column of lying snow: its middle, where it rests and how tall it is when whole, in px. */
data class SnowPiece(val x: Float, val base: Float, val height: Float) {
    val middle get() = x to base - height / 2
}

/**
 * Snow resting on a card's (or button's) top edge between [left] and [right]: it rises [rise] above the edge,
 * reaches 1 dp into it (2 with its shadow), follows the rounded corners and thins out in them.
 */
fun Density.edgeSnow(left: Float, right: Float, top: Float, radius: Float, rise: Float, phase: Float): List<SnowPiece> {
    val r = minOf(radius, (right - left) / 2)
    if (right - left <= 0f) return emptyList()
    val inside = 1.dp.toPx()
    val from = left + r * 0.45f
    val to = right - r * 0.45f
    val count = ceil((to - from) / 4.dp.toPx()).toInt().coerceAtLeast(1)
    return (0..count).map { i ->
        val x = from + (to - from) * i / count
        val d = minOf(x - left, right - x)
        val edge = if (d < r) r - sqrt(r * r - (r - d) * (r - d)) else 0f
        val t = ((d - r * 0.35f) / (r * 1.3f)).coerceIn(0f, 1f)
        // Between 0.6 and 1 of the rise, so the drifts show.
        val wave = 0.6f + 0.4f * ((snowWave(x / 1.dp.toPx() * 1.6f + phase) - 0.4f) / 0.6f)
        SnowPiece(x, top + edge + inside, inside + rise * wave * t * (2 - t))
    }
}

/** The wave of lying snow at [x] dp, between 0.4 and 1. */
fun snowWave(x: Float): Float = 0.7f + 0.2f * sin(x / 13f) + 0.1f * sin(x / 4.7f)

private val SnowShade = Color(0xFFDCE9F5)
/** The outline of snow that lies against a light ground, where white would not show. */
private val SnowEdge = Color(0xFFB9CDE0)
private const val STEP_MS = 100L
private const val FLAKE_MS = 700L

/** What one card holds: its regions and how much snow each column has (1 is whole). */
private class Lying {
    var regions = emptyList<List<SnowPiece>>()
    var levels = emptyList<FloatArray>()
    var version by mutableIntStateOf(0)
    var sweeps by mutableIntStateOf(0)

    fun fill() {
        levels.forEach { it.fill(1f) }
        version++
    }
}

/** A grain falling from ([x], [y]) by ([dx], [dy]); [born] 0 until its first frame. */
private data class Flake(val x: Float, val y: Float, val dx: Float, val dy: Float, val size: Float, val born: Long)

private var lastTick = 0L

/**
 * One path per unswept run of columns: the wavy top, each column as tall as its level, and back along where
 * it rests ([below] lower, for the shadow).
 */
private fun snowPath(pieces: List<SnowPiece>, levels: FloatArray, below: Float): Path {
    val path = Path()
    var i = 0
    while (i < pieces.size) {
        if (levels[i] <= 0f) { i++; continue }
        var end = i
        while (end + 1 < pieces.size && levels[end + 1] > 0f) end++
        path.moveTo(pieces[i].x, pieces[i].base + below)
        for (n in i..end) path.lineTo(pieces[n].x, pieces[n].base - pieces[n].height * levels[n])
        for (n in end downTo i) path.lineTo(pieces[n].x, pieces[n].base + below)
        path.close()
        i = end + 1
    }
    return path
}

/** The wavy top alone of each unswept run. */
private fun snowCrest(pieces: List<SnowPiece>, levels: FloatArray): Path {
    val path = Path()
    var open = false
    pieces.forEachIndexed { i, piece ->
        if (levels[i] <= 0f) {
            open = false
        } else {
            val y = piece.base - piece.height * levels[i]
            if (open) path.lineTo(piece.x, y) else path.moveTo(piece.x, y)
            open = true
        }
    }
    return path
}

/** A region painted once into a picture; each frame only puts the picture up. */
private fun Density.picture(pieces: List<SnowPiece>, levels: FloatArray, width: Int, onLight: Boolean): Pair<ImageBitmap, Offset>? {
    if (pieces.isEmpty() || width <= 0) return null
    val below = 1.dp.toPx()
    val line = 1.dp.toPx()
    // Half the outline lies above the snow.
    val top = floor(pieces.minOf { it.base - it.height } - line)
    val height = ceil(pieces.maxOf { it.base } + below - top).toInt()
    if (height <= 0) return null
    val bitmap = ImageBitmap(width, height)
    val shade = snowPath(pieces, levels, below)
    val white = snowPath(pieces, levels, 0f)
    CanvasDrawScope().draw(this, androidx.compose.ui.unit.LayoutDirection.Ltr, Canvas(bitmap), Size(width.toFloat(), height.toFloat())) {
        drawContext.transform.translate(0f, -top)
        drawPath(shade, SnowShade)
        drawPath(white, if (onLight) SnowShade else Color.White)
        if (onLight) drawPath(snowCrest(pieces, levels), SnowEdge, style = Stroke(line))
    }
    return bitmap to Offset(0f, top)
}

/**
 * Snow lying on whatever this modifier is on, drawn over it. A drag that starts sideways (from a point
 * [reach] allows) sweeps it; taps and up-and-down drags are left alone, and the screen reader sees nothing.
 * Swept snow gathers again after a while, and is whole whenever the screen is come back to. The drawing and
 * the finger's ground reach [above] dp over the node without moving anything; the sizes handed to [regions]
 * and [reach] include it.
 */
@Composable
fun rememberSnow(
    above: Dp,
    regions: Density.(Size) -> List<List<SnowPiece>>,
    reach: Density.(Offset) -> Boolean,
    onSwept: () -> Unit = {},
    tap: Density.(Offset) -> Unit = {},
    onLight: (Int) -> Boolean = { false },
): Modifier {
    val context = LocalContext.current
    val density = LocalDensity.current
    val haptics = rememberHaptics()
    val lying = remember { Lying() }
    val flakes = remember { mutableStateListOf<Flake>() }
    var now by remember { mutableLongStateOf(0L) }
    val swept by rememberUpdatedState(onSwept)
    val tapped by rememberUpdatedState(tap)

    fun grain(x: Float, y: Float, dx: Float, dy: Float, i: Int) {
        if (flakes.size < 60) flakes.add(Flake(x, y, dx, dy, with(density) { (1.5f + i % 3).dp.toPx() }, 0L))
    }

    fun erase(from: Offset, to: Offset) {
        val radius = with(density) { SnowSweep.RADIUS_DP.dp.toPx() }
        var any = false
        lying.regions.forEachIndexed { r, region ->
            val levels = lying.levels[r]
            val touched = SnowSweep.touched(region.map { it.middle }, from.x, from.y, to.x, to.y, radius)
            val fell = SnowSweep.erase(levels, touched)
            if (fell.isEmpty()) return@forEachIndexed
            any = true
            if (!motionReduced(context)) {
                fell.filter { it % 3 == 0 }.forEach { i ->
                    val p = region[i]
                    grain(p.x, p.base - p.height / 2, with(density) { ((i % 7 - 3) * 2).dp.toPx() }, with(density) { 70.dp.toPx() }, i)
                }
            }
        }
        if (!any) return
        lying.version++
        lying.sweeps++
        val time = SystemClock.uptimeMillis()
        if (time - lastTick >= SnowSweep.HAPTIC_GAP_MS) {
            lastTick = time
            haptics.select()
        }
        swept()
    }

    // Three seconds after the last sweep it starts to gather again; a new sweep starts the wait over.
    LaunchedEffect(lying.sweeps) {
        if (lying.sweeps == 0) return@LaunchedEffect
        delay(SnowSweep.REFILL_DELAY_MS)
        if (motionReduced(context)) {
            lying.fill()
            return@LaunchedEffect
        }
        var step = 0
        do {
            delay(STEP_MS)
            var short = false
            lying.levels.forEach { if (SnowSweep.refill(it, STEP_MS)) short = true }
            lying.version++
            // A few grains come down on what is filling.
            if (++step % 5 == 0) {
                lying.regions.forEachIndexed { r, region ->
                    val open = region.indices.filter { lying.levels[r][it] < 1f }
                    if (open.isNotEmpty()) {
                        val i = open[(step * 7) % open.size]
                        val p = region[i]
                        val fall = with(density) { 16.dp.toPx() }
                        grain(p.x, p.base - p.height * lying.levels[r][i] - fall, 0f, fall, i)
                    }
                }
            }
        } while (short)
    }

    val lifecycle = LocalLifecycleOwner.current.lifecycle
    DisposableEffect(lifecycle) {
        val observer = LifecycleEventObserver { _, event ->
            if (event == Lifecycle.Event.ON_STOP) {
                flakes.clear()
                lying.fill()
                lying.sweeps = 0
            }
        }
        lifecycle.addObserver(observer)
        onDispose { lifecycle.removeObserver(observer) }
    }

    LaunchedEffect(flakes.isNotEmpty()) {
        while (flakes.isNotEmpty()) {
            withFrameMillis { time ->
                now = time
                for (i in flakes.indices) if (flakes[i].born == 0L) flakes[i] = flakes[i].copy(born = time)
                flakes.removeAll { time - it.born > FLAKE_MS }
            }
        }
    }

    val gesture = Modifier.pointerInput(Unit) {
        awaitEachGesture {
            val down = awaitFirstDown(requireUnconsumed = false)
            if (!density.reach(down.position)) return@awaitEachGesture
            var last = down.position
            var sweeping = false
            while (true) {
                val change = awaitPointerEvent().changes.firstOrNull { it.id == down.id } ?: break
                if (!change.pressed) {
                    // Lifted where it went down: a tap on the snow that nothing under it took.
                    if (!sweeping && !change.isConsumed && change.previousPressed) density.tapped(down.position)
                    break
                }
                if (!sweeping) {
                    // Something inside (a row that slides sideways) took it.
                    if (change.isConsumed) break
                    val moved = change.position - down.position
                    when (SnowSweep.gesture(moved.x, moved.y, viewConfiguration.touchSlop)) {
                        SnowSweep.Gesture.UNDECIDED -> continue
                        SnowSweep.Gesture.SCROLL -> break
                        SnowSweep.Gesture.SWEEP -> sweeping = true
                    }
                }
                erase(last, change.position)
                last = change.position
                // Taken: the card's click and the page's scroll are called off.
                change.consume()
            }
        }
    }

    val taller = Modifier.layout { measurable, constraints ->
        val extra = above.roundToPx()
        val placeable = measurable.measure(constraints.offset(vertical = extra))
        layout(placeable.width, placeable.height - extra) { placeable.place(0, -extra) }
    }
    return taller.then(gesture).drawWithCache {
        lying.version
        val made = regions(size)
        if (lying.levels.map { it.size } != made.map { it.size }) lying.levels = made.map { FloatArray(it.size) { 1f } }
        lying.regions = made
        val pictures = made.indices.mapNotNull { picture(made[it], lying.levels[it], ceil(size.width).toInt(), onLight(it)) }
        onDrawWithContent {
            drawContent()
            pictures.forEach { (image, at) -> drawImage(image, at) }
            for (flake in flakes) {
                val t = if (flake.born == 0L) 0f else ((now - flake.born) / FLAKE_MS.toFloat()).coerceIn(0f, 1f)
                drawCircle(Color.White.copy(alpha = 1f - t), flake.size, Offset(flake.x + flake.dx * t, flake.y + flake.dy * t * t))
            }
        }
    }.padding(top = above)
}

/**
 * The thin snow on top of a card (4 to 8 dp over its edge), where the screen carries snow. Its thickness and
 * wave differ from card to card. Put it first on the card, before it is clipped.
 */
@Composable
fun Modifier.snowCard(radius: Dp, rise: Dp? = null, onTap: (() -> Unit)? = null): Modifier {
    if (!LocalSnow.current) return this
    val seed = currentCompositeKeyHash.toString().hashCode() and 0x7fffffff
    val above = 10.dp
    val snow = rememberSnow(
        above = above,
        regions = { size ->
            val tall = (rise ?: (5 + seed % 4).dp).toPx()
            listOf(edgeSnow(0f, size.width, above.toPx(), radius.toPx(), tall, (seed % 211).toFloat()))
        },
        // A strip around the snow; further down the card is left as it was.
        reach = { it.y <= above.toPx() + SnowSweep.RADIUS_DP.dp.toPx() },
        // The snow over the edge opens the card too.
        tap = { if (it.y < above.toPx()) onTap?.invoke() },
    )
    return then(snow)
}
