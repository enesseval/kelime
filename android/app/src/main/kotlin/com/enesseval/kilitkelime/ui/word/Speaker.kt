package com.enesseval.kilitkelime.ui.word

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.model.SpeechEngine
import com.enesseval.kilitkelime.core.model.SpeechVoice
import java.util.Locale

private const val GOOGLE_ENGINE = "com.google.android.tts"

/**
 * Pronunciation with Android TextToSpeech: en-US, other languages' cards in their own voice (port of `Speaker.swift`).
 * Where the phone's engine has no voice for a language (Samsung's has no Arabic), Google's reads that one, if it
 * can right away. Nothing ever asks the learner to download a voice.
 */
class Speaker(context: Context) {
    private val app = context.applicationContext
    private var ready = false
    private var pending: String? = null
    private var closed = false
    var rate: Float = 0.9f
    /** The other languages the phone's engine has a voice for; null until it answers. Theirs are never read in English. */
    private var voices by mutableStateOf<Set<String>?>(null)
    /** Google's engine, opened only for a language the phone's own lacks, and what it can read of those. */
    private var google: TextToSpeech? = null
    private var googleVoices by mutableStateOf(emptySet<String>())

    // Last: a failing engine answers from inside its own constructor, so everything above has to exist.
    private val tts: TextToSpeech = TextToSpeech(app) { status -> onDefault(status) }

    private fun onDefault(status: Int) {
        if (status != TextToSpeech.SUCCESS) {
            voices = emptySet()
            return
        }
        // Posted: `tts` may not be assigned yet.
        Handler(Looper.getMainLooper()).post {
            if (closed) return@post
            voices = speakable(tts, Languages.extra.map { it.code })
            ready = true
            pending?.let { say(tts, it, voice(Languages.EN)) }
            pending = null
        }
    }

    private fun engine(code: String): SpeechEngine {
        val own = voices ?: return SpeechEngine.NONE
        if (code !in own) openGoogle()
        return SpeechEngine.choose(code in own, code in googleVoices)
    }

    private fun openGoogle() {
        if (google != null || closed) return
        val installed = runCatching { tts.defaultEngine != GOOGLE_ENGINE && tts.engines.any { it.name == GOOGLE_ENGINE } }
        if (installed.getOrDefault(false) != true) return
        google = TextToSpeech(app, { status ->
            if (status == TextToSpeech.SUCCESS) Handler(Looper.getMainLooper()).post {
                val engine = google ?: return@post
                if (!closed) googleVoices = Languages.extra.map { it.code }.filter { it !in voices.orEmpty() && installed(engine, it) != null }.toSet()
            }
        }, GOOGLE_ENGINE)
    }

    fun canSpeak(code: String): Boolean = code == Languages.EN || engine(code) != SpeechEngine.NONE

    private fun speakable(engine: TextToSpeech, codes: List<String>): Set<String> =
        codes.filter { available(engine, voice(it)) != null }.toSet()

    /** [locale], else another installed voice of its language (ar-SA → another Arabic one); null when there is none. */
    private fun available(engine: TextToSpeech, locale: Locale): Locale? =
        listOf(locale, Locale(locale.language)).firstOrNull { engine.isLanguageAvailable(it) >= TextToSpeech.LANG_AVAILABLE }
            ?: runCatching {
                engine.voices?.firstOrNull {
                    it.locale.language == locale.language && TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED !in it.features
                }?.locale
            }.getOrNull()

    private fun voice(code: String): Locale = Locale.forLanguageTag(Languages.of(code)?.speech ?: Languages.english.speech)

    fun speak(text: String, code: String = Languages.EN) {
        if (code == Languages.EN) {
            if (ready) say(tts, text, voice(code)) else pending = text
            return
        }
        when (engine(code)) {
            SpeechEngine.DEFAULT -> say(tts, text, voice(code))
            SpeechEngine.GOOGLE -> google?.let { sayInstalled(it, text, code) }
            SpeechEngine.NONE -> Unit
        }
    }

    /** The engine's voice for [code] that is on the phone already; setting a language alone could pick another. */
    private fun installed(engine: TextToSpeech, code: String): android.speech.tts.Voice? = runCatching {
        val all = engine.voices.orEmpty()
        val listed = all.map {
            SpeechVoice(
                it.name, it.locale.language, it.locale.country,
                needsDownload = TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED in it.features,
                needsNetwork = it.isNetworkConnectionRequired,
            )
        }
        val locale = voice(code)
        val name = SpeechVoice.installed(listed, locale.language, locale.country)
        all.firstOrNull { it.name == name }
    }.getOrNull()

    private fun sayInstalled(engine: TextToSpeech, text: String, code: String) {
        if (engine.setVoice(installed(engine, code) ?: return) != TextToSpeech.SUCCESS) return
        play(engine, text)
    }

    private fun say(engine: TextToSpeech, text: String, locale: Locale) {
        if (engine.setLanguage(available(engine, locale) ?: return) < TextToSpeech.LANG_AVAILABLE) return
        play(engine, text)
    }

    private fun play(engine: TextToSpeech, text: String) {
        engine.setSpeechRate(rate)
        engine.speak(text, TextToSpeech.QUEUE_FLUSH, null, "kelime")
    }

    fun shutdown() {
        closed = true
        tts.shutdown()
        google?.shutdown()
    }
}
