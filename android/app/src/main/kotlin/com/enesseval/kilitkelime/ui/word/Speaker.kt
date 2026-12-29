package com.enesseval.kilitkelime.ui.word

import android.content.Context
import android.speech.tts.TextToSpeech
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.enesseval.kilitkelime.core.model.Languages
import java.util.Locale

/** Pronunciation with Android TextToSpeech: en-US, other languages' cards in their own voice (port of `Speaker.swift`). */
class Speaker(context: Context) : TextToSpeech.OnInitListener {
    private val tts = TextToSpeech(context.applicationContext, this)
    private var ready = false
    private var pending: Pair<String, Locale>? = null
    var rate: Float = 0.9f
    /** The other languages the device has a voice for; none until the engine answers. Theirs are never read in English. */
    private var voices by mutableStateOf(emptySet<String>())

    fun canSpeak(code: String): Boolean = code == Languages.EN || code in voices

    override fun onInit(status: Int) {
        if (status == TextToSpeech.SUCCESS) {
            voices = Languages.extra.filter { available(voice(it.code)) != null }.map { it.code }.toSet()
            ready = true
            pending?.let { say(it.first, it.second) }
            pending = null
        }
    }

    /** [locale], else any voice of its language (ar-SA → another Arabic one); null when the device has none. */
    private fun available(locale: Locale): Locale? =
        listOf(locale, Locale(locale.language)).firstOrNull { tts.isLanguageAvailable(it) >= TextToSpeech.LANG_AVAILABLE }
            ?: runCatching { tts.voices?.firstOrNull { it.locale.language == locale.language }?.locale }.getOrNull()

    private fun voice(code: String): Locale = Locale.forLanguageTag(Languages.of(code)?.speech ?: Languages.english.speech)

    fun speak(text: String, code: String = Languages.EN) {
        if (!canSpeak(code)) return
        val locale = voice(code)
        if (!ready) {
            pending = text to locale
            return
        }
        say(text, locale)
    }

    private fun say(text: String, locale: Locale) {
        if (tts.setLanguage(available(locale) ?: return) < TextToSpeech.LANG_AVAILABLE) return
        tts.setSpeechRate(rate)
        tts.speak(text, TextToSpeech.QUEUE_FLUSH, null, "kelime")
    }

    fun shutdown() = tts.shutdown()
}
