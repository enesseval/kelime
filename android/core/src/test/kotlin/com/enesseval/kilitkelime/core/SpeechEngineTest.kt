package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.model.SpeechEngine
import com.enesseval.kilitkelime.core.model.SpeechVoice
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class SpeechEngineTest {
    @Test fun thePhonesEngineComesFirstAndGoogleOnlyFillsTheGap() {
        assertEquals(SpeechEngine.DEFAULT, SpeechEngine.choose(defaultSpeaks = true, googleSpeaks = false))
        assertEquals(SpeechEngine.DEFAULT, SpeechEngine.choose(defaultSpeaks = true, googleSpeaks = true))
        assertEquals(SpeechEngine.GOOGLE, SpeechEngine.choose(defaultSpeaks = false, googleSpeaks = true))
        assertEquals(SpeechEngine.NONE, SpeechEngine.choose(defaultSpeaks = false, googleSpeaks = false))
    }

    @Test fun onlyAVoiceAlreadyOnThePhoneCounts() {
        fun voice(name: String, country: String, download: Boolean = false, network: Boolean = false, language: String = "ar") =
            SpeechVoice(name, language, country, download, network)
        assertNull(SpeechVoice.installed(emptyList(), "ar", "SA"))
        assertNull(SpeechVoice.installed(listOf(voice("a", "SA", download = true), voice("b", "SA", network = true)), "ar", "SA"))
        assertNull(SpeechVoice.installed(listOf(voice("c", "FR", language = "fr")), "ar", "SA"))
        assertEquals("e", SpeechVoice.installed(listOf(voice("a", "SA", download = true), voice("e", "XA")), "ar", "SA"))
        assertEquals("z", SpeechVoice.installed(listOf(voice("a", "EG"), voice("z", "SA")), "ar", "SA"))
    }
}
