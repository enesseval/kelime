package com.enesseval.kilitkelime.ui.word

import android.content.Context
import android.speech.tts.TextToSpeech
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import java.util.Locale

/** Pronunciation with Android TextToSpeech: en-US, German cards in de-DE (port of `Speaker.swift`). */
class Speaker(context: Context) : TextToSpeech.OnInitListener {
    private val tts = TextToSpeech(context.applicationContext, this)
    private var ready = false
    private var pending: Pair<String, Locale>? = null
    var rate: Float = 0.9f
    /** Whether the device has a German voice; false until the engine answers. German is never read in English. */
    var germanAvailable by mutableStateOf(false)
        private set

    override fun onInit(status: Int) {
        if (status == TextToSpeech.SUCCESS) {
            germanAvailable = tts.isLanguageAvailable(Locale.GERMANY) >= TextToSpeech.LANG_AVAILABLE
            ready = true
            pending?.let { say(it.first, it.second) }
            pending = null
        }
    }

    fun speak(text: String, german: Boolean = false) {
        if (german && !germanAvailable) return
        val locale = if (german) Locale.GERMANY else Locale.US
        if (!ready) {
            pending = text to locale
            return
        }
        say(text, locale)
    }

    private fun say(text: String, locale: Locale) {
        if (tts.setLanguage(locale) < TextToSpeech.LANG_AVAILABLE) return
        tts.setSpeechRate(rate)
        tts.speak(text, TextToSpeech.QUEUE_FLUSH, null, "kelime")
    }

    fun shutdown() = tts.shutdown()
}
