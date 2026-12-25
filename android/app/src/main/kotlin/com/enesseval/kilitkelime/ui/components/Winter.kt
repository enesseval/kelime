package com.enesseval.kilitkelime.ui.components

import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.CompositionLocalProvider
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
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.nestedscroll.NestedScrollConnection
import androidx.compose.ui.input.nestedscroll.NestedScrollSource
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.platform.LocalContext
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
    val phoneDark = isSystemInDarkTheme()
    return settings?.let { WinterTheme.active(app.model.clock.today, it.winterTheme, phoneDark) } == true
}

/** Whether the cards of this screen carry snow: set for the main tabs and the pages they open. */
val LocalSnow = compositionLocalOf { false }

/** A page opened from a main tab: its cards carry snow. */
@Composable
fun Snowy(content: @Composable () -> Unit) {
    CompositionLocalProvider(LocalSnow provides winterOn(), content = content)
}

/** A main tab's background, with the snow falling behind its content. */
@Composable
fun WinterBackdrop(content: @Composable () -> Unit) {
    val winter = winterOn()
    // The snow holds still while the page scrolls: two things moving at once cost frames on a slow phone.
    val scrolls = remember { ScrollWatch() }
    Box(Modifier.fillMaxSize().background(Palette.current.background).nestedScroll(scrolls)) {
        if (winter) SnowFall(Modifier.fillMaxWidth().height(220.dp), scrolls)
        CompositionLocalProvider(LocalSnow provides winter, content = content)
    }
}

/** 18 flakes, slow; still nothing with animations removed, and stopped in the background and in power saving. */
@Composable
fun SnowFall(modifier: Modifier, scrolls: ScrollWatch? = null) {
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
            var last = 0L
            var quietFrom = 0L
            while (true) withFrameMillis { now ->
                if (scrolls?.take() == true) quietFrom = now + SCROLL_REST_MS
                // The snow's own time: it goes on from where it stopped, with no jump.
                if (last != 0L && now >= quietFrom) time += now - last
                last = now
            }
        }
    }
    if (saving || reduced) return
    val color = Color.White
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

private const val SCROLL_REST_MS = 200L

/** Notes that something under it scrolled, by finger or by fling; it takes none of the movement. */
class ScrollWatch : NestedScrollConnection {
    private var scrolled = false

    override fun onPreScroll(available: Offset, source: NestedScrollSource): Offset {
        if (available.y != 0f) scrolled = true
        return Offset.Zero
    }

    fun take(): Boolean = scrolled.also { scrolled = false }
}
