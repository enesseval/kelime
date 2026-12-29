package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.model.SpeechEngine
import org.junit.Assert.assertEquals
import org.junit.Test

class SpeechEngineTest {
    @Test fun thePhonesEngineComesFirstAndGoogleOnlyFillsTheGap() {
        assertEquals(SpeechEngine.DEFAULT, SpeechEngine.choose(defaultSpeaks = true, googleSpeaks = false))
        assertEquals(SpeechEngine.DEFAULT, SpeechEngine.choose(defaultSpeaks = true, googleSpeaks = true))
        assertEquals(SpeechEngine.GOOGLE, SpeechEngine.choose(defaultSpeaks = false, googleSpeaks = true))
        assertEquals(SpeechEngine.NONE, SpeechEngine.choose(defaultSpeaks = false, googleSpeaks = false))
    }
}
