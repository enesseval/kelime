package com.enesseval.kilitkelime.ui.components

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalContext

/**
 * Vibration for taps, right and wrong answers (docs/V1_4_PLAN.md §9.5). It goes to the vibrator itself:
 * the view's haptic feedback (Compose `Confirm`/`Reject`) does nothing when the phone's touch feedback is off or
 * the system lacks the constant, which is why the 1.4.0 ones were not felt. It still follows the system's
 * "touch vibration" switch, and there is no setting of its own. No vibration for navigation or scrolling.
 */
class Haptics(private val context: Context) {
    private val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= 31) {
        context.getSystemService(VibratorManager::class.java)?.defaultVibrator
    } else {
        @Suppress("DEPRECATION") context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
    }

    private fun enabled() = vibrator?.hasVibrator() == true &&
        Settings.System.getInt(context.contentResolver, Settings.System.HAPTIC_FEEDBACK_ENABLED, 1) != 0

    private fun play(effect: VibrationEffect) {
        if (enabled()) runCatching { vibrator?.vibrate(effect) }
    }

    /** A light tick: a key, a letter the finger reached, a card picked. */
    fun select() = play(
        if (Build.VERSION.SDK_INT >= 29) VibrationEffect.createPredefined(VibrationEffect.EFFECT_TICK)
        else VibrationEffect.createOneShot(10, VibrationEffect.DEFAULT_AMPLITUDE),
    )

    /** Two short pulses: right, found, finished. */
    fun success() = play(VibrationEffect.createWaveform(longArrayOf(0, 28, 60, 28), -1))

    /** Three quick pulses: wrong. */
    fun error() = play(VibrationEffect.createWaveform(longArrayOf(0, 45, 45, 45, 45, 45), -1))
}

@Composable
fun rememberHaptics(): Haptics {
    val context = LocalContext.current
    return remember(context) { Haptics(context.applicationContext) }
}
