package com.enesseval.kilitkelime.ui.components

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.PowerManager
import android.provider.Settings
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameMillis
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.RoundRect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.repeatOnLifecycle
import com.enesseval.kilitkelime.BuildConfig
import com.enesseval.kilitkelime.core.model.WinterTheme
import com.enesseval.kilitkelime.ui.LocalApp
import com.enesseval.kilitkelime.ui.theme.Palette
import kotlin.math.sin

/** The system's "remove animations": the animator scale is zero. */
fun motionReduced(context: Context): Boolean =
    Settings.Global.getFloat(context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f

/** The winter look is on today (docs/SYNC.md, 2026-12-25 §6); never in the store screenshot mode. */
@Composable
fun winterOn(): Boolean {
    val app = LocalApp.current
    val settings by app.model.prefs.flow.collectAsState(initial = null)
    if (BuildConfig.DEBUG && app.model.devShot) return false
    return settings?.let { WinterTheme.active(app.model.clock.today, it.winterTheme) } == true
}

/** A main tab's background, with the snow falling behind its content. */
@Composable
fun WinterBackdrop(content: @Composable () -> Unit) {
    Box(Modifier.fillMaxSize().background(Palette.current.background)) {
        if (winterOn()) SnowFall(Modifier.fillMaxWidth().height(220.dp))
        content()
    }
}

/** 18 flakes, slow; still nothing with animations removed, and stopped in the background and in power saving. */
@Composable
private fun SnowFall(modifier: Modifier) {
    val context = LocalContext.current
    val lifecycle = LocalLifecycleOwner.current.lifecycle
    val power = remember { context.getSystemService(PowerManager::class.java) }
    var saving by remember { mutableStateOf(power.isPowerSaveMode) }
    DisposableEffect(Unit) {
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(c: Context, i: Intent) { saving = power.isPowerSaveMode }
        }
        context.registerReceiver(receiver, IntentFilter(PowerManager.ACTION_POWER_SAVE_MODE_CHANGED))
        onDispose { context.unregisterReceiver(receiver) }
    }
    var reduced by remember { mutableStateOf(motionReduced(context)) }
    var time by remember { mutableLongStateOf(0L) }
    LaunchedEffect(saving, lifecycle) {
        lifecycle.repeatOnLifecycle(Lifecycle.State.RESUMED) {
            reduced = motionReduced(context)
            if (saving || reduced) return@repeatOnLifecycle
            while (true) withFrameMillis { time = it }
        }
    }
    if (saving || reduced) return
    val color = if (isSystemInDarkTheme()) Color.White else Color(0xFF9DB4CC)
    // Its own layer: a frame redraws the snow alone, not the screen over it.
    Canvas(modifier.graphicsLayer()) {
        val seconds = time / 1000f
        repeat(18) { i ->
            val diameter = (2 + i % 3).dp.toPx()
            val speed = (9 + i * 7 % 11).dp.toPx()
            val y = (seconds * speed + size.height * (i * 37 % 18) / 18f) % size.height
            val x = size.width * ((i * 53 % 100) + 0.5f) / 100f + sin(seconds * 0.6f + i) * 6.dp.toPx()
            drawCircle(color.copy(alpha = 0.25f + 0.25f * (i % 5) / 4f), diameter / 2, Offset(x, y))
        }
    }
}

private val SnowShade = Color(0xFFDCE9F5)

/** One strip of lying snow: a soft wavy edge, white over a faint blue shadow. [height] of a piece at x, in px. */
fun DrawScope.snowPiece(x: Float, top: Float, height: Float, step: Float) {
    val corner = CornerRadius(step, step)
    drawRoundRect(SnowShade, Offset(x - step, top - step * 2), Size(step * 2, height + step * 2 + 1.5.dp.toPx()), corner)
    drawRoundRect(Color.White, Offset(x - step, top - step * 2), Size(step * 2, height + step * 2), corner)
}

/** The wave of lying snow at [x] dp, between 0.4 and 1. */
fun snowWave(x: Float): Float = 0.7f + 0.2f * sin(x / 13f) + 0.1f * sin(x / 4.7f)

/** Thin snow (8 dp at most) on a card's top edge; it takes no touches and cannot be swept. */
fun Modifier.winterCap(on: Boolean, radius: Dp): Modifier = if (!on) this else drawWithContent {
    drawContent()
    val r = radius.toPx()
    val shape = Path().apply { addRoundRect(RoundRect(Rect(Offset.Zero, size), CornerRadius(r, r))) }
    val step = 4.dp.toPx()
    clipPath(shape) {
        var x = 0f
        while (x <= size.width) {
            snowPiece(x, 0f, 6.5.dp.toPx() * snowWave(x / 1.dp.toPx()), step)
            x += step
        }
    }
}
