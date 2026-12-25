package com.enesseval.kilitkelime.ui.today

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameMillis
import androidx.compose.ui.Modifier
import androidx.compose.ui.composed
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.RoundRect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp
import com.enesseval.kilitkelime.core.model.SnowSweep
import com.enesseval.kilitkelime.ui.components.motionReduced
import com.enesseval.kilitkelime.ui.components.rememberHaptics
import com.enesseval.kilitkelime.ui.components.snowPiece
import com.enesseval.kilitkelime.ui.components.snowWave

/** The snow lying on the campaign card. What was swept stays away until the app is started again. */
private object Swept {
    var cap by mutableStateOf(emptySet<Int>())
    var button by mutableStateOf(emptySet<Int>())
}

/** A new opening of the app: the snow is back. */
fun resetCampaignSnow() {
    Swept.cap = emptySet()
    Swept.button = emptySet()
}

private data class Flake(val x: Float, val y: Float, val drift: Float, val size: Float, val born: Long)

private const val FALL_MS = 700L

/** A piece of snow: its middle (where the finger looks for it), top and height, in px. */
private data class Piece(val x: Float, val top: Float, val height: Float) {
    val middle get() = x to top + height / 2
}

/** Along the card's top, 12 dp at most, stopping before the ×. */
private fun Density.capPieces(width: Float): List<Piece> {
    val step = 4.dp.toPx()
    val end = width - 48.dp.toPx()
    return generateSequence(0f) { it + step }.takeWhile { it <= end }.map { x ->
        val taper = ((end - x) / 24.dp.toPx()).coerceIn(0.2f, 1f)
        Piece(x, 0f, 11.dp.toPx() * snowWave(x / 1.dp.toPx()) * taper)
    }.toList()
}

/** On the button's upper third: thin over the middle, where the word is, heaped in the corners. */
private fun Density.buttonPieces(button: Rect): List<Piece> {
    if (button.isEmpty) return emptyList()
    val step = 4.dp.toPx()
    return generateSequence(button.left) { it + step }.takeWhile { it <= button.right }.map { x ->
        val corner = (1f - minOf(x - button.left, button.right - x) / 40.dp.toPx()).coerceIn(0f, 1f)
        val height = 8.dp.toPx() * snowWave(x / 1.dp.toPx() + 7f) + 8.dp.toPx() * corner
        Piece(x, button.top, minOf(height, button.height / 3))
    }.toList()
}

/**
 * The snow over the card: [modifier] takes the sweeping finger, [content] draws the snow. Only a drag that
 * starts sideways is taken; a tap goes to the card's button and an up-and-down drag scrolls the page.
 */
class CampaignSnow(val modifier: Modifier, val content: @Composable (Modifier) -> Unit)

@Composable
fun rememberCampaignSnow(button: () -> Rect, onSwept: () -> Unit): CampaignSnow {
    val context = LocalContext.current
    val density = LocalDensity.current
    val haptics = rememberHaptics()
    val flakes = remember { mutableStateListOf<Flake>() }
    var now by remember { mutableLongStateOf(0L) }
    var width by remember { mutableStateOf(0f) }
    var lastTick by remember { mutableLongStateOf(0L) }
    val swept by rememberUpdatedState(onSwept)
    val buttonRect by rememberUpdatedState(button)

    fun erase(pieces: List<Piece>, before: Set<Int>, from: Offset, to: Offset): Set<Int> {
        val radius = with(density) { SnowSweep.RADIUS_DP.dp.toPx() }
        val touched = SnowSweep.touched(pieces.map { it.middle }, from.x, from.y, to.x, to.y, radius) - before
        if (touched.isEmpty()) return before
        val after = SnowSweep.gone(pieces.size, before, touched)
        if (!motionReduced(context)) {
            (after - before).forEach { i ->
                if (i % 2 == 0 && flakes.size < 120) {
                    val piece = pieces[i]
                    flakes.add(Flake(piece.x, piece.top + piece.height / 2, (i % 7 - 3) * 2f, with(density) { (1.5f + i % 3).dp.toPx() }, now))
                }
            }
        }
        val time = android.os.SystemClock.uptimeMillis()
        if (time - lastTick >= SnowSweep.HAPTIC_GAP_MS) {
            lastTick = time
            haptics.select()
        }
        swept()
        return after
    }

    LaunchedEffect(flakes.isNotEmpty()) {
        while (flakes.isNotEmpty()) {
            withFrameMillis { time ->
                now = time
                // A flake made before the first frame starts falling now.
                for (i in flakes.indices) if (flakes[i].born == 0L) flakes[i] = flakes[i].copy(born = time)
                flakes.removeAll { time - it.born > FALL_MS }
            }
        }
    }

    val gesture = Modifier.pointerInput(Unit) {
        awaitEachGesture {
            val down = awaitFirstDown(requireUnconsumed = false)
            var last = down.position
            var sweeping = false
            while (true) {
                val change = awaitPointerEvent().changes.firstOrNull { it.id == down.id } ?: break
                if (!change.pressed) break
                if (!sweeping) {
                    if (change.isConsumed) break
                    val moved = change.position - down.position
                    when (SnowSweep.gesture(moved.x, moved.y, viewConfiguration.touchSlop)) {
                        SnowSweep.Gesture.UNDECIDED -> continue
                        SnowSweep.Gesture.SCROLL -> break
                        SnowSweep.Gesture.SWEEP -> sweeping = true
                    }
                }
                Swept.cap = erase(density.capPieces(width), Swept.cap, last, change.position)
                Swept.button = erase(density.buttonPieces(buttonRect()), Swept.button, last, change.position)
                last = change.position
                // Taken: the button's click and the page's scroll are called off.
                change.consume()
            }
        }
    }

    return CampaignSnow(gesture) { modifier ->
        // No pointer input of its own and no semantics: touches and the screen reader pass through.
        Canvas(modifier) {
            if (width != size.width) width = size.width
            val step = 4.dp.toPx()
            capPieces(size.width).forEachIndexed { i, p -> if (i !in Swept.cap) snowPiece(p.x, p.top, p.height, step) }
            val rect = button()
            if (!rect.isEmpty) {
                val r = 14.dp.toPx()
                clipPath(Path().apply { addRoundRect(RoundRect(rect, CornerRadius(r, r))) }) {
                    buttonPieces(rect).forEachIndexed { i, p -> if (i !in Swept.button) snowPiece(p.x, p.top, p.height, step) }
                }
            }
            for (flake in flakes) {
                val t = if (flake.born == 0L) 0f else ((now - flake.born) / FALL_MS.toFloat()).coerceIn(0f, 1f)
                drawCircle(
                    Color.White.copy(alpha = 1f - t), flake.size,
                    Offset(flake.x + flake.drift.dp.toPx() * t, flake.y + 70.dp.toPx() * t * t),
                )
            }
        }
    }
}
