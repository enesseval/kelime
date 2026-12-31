package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.model.CEFRLevel
import com.enesseval.kilitkelime.core.model.Card
import com.enesseval.kilitkelime.core.model.PartOfSpeech
import org.junit.Assert.assertEquals
import org.junit.Test

class ClosedLineTest {
    private fun card(lang: String) = Card("x", "a", PartOfSpeech.entries.first(), CEFRLevel.entries.first(), listOf("b"), "c.", "d.", lang = lang)

    @Test
    fun onlyARightToLeftLineGetsTheMark() {
        assertEquals("c.\u200F", card("ar").closed("c."))
        assertEquals("c.", card("en").closed("c."))
        assertEquals("c.", card("ru").closed("c."))
    }
}
