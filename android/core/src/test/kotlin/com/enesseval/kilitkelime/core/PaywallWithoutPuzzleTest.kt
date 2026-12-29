package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.model.PaywallText
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Russian and Arabic have no crossword, so nothing sold to their learners names one (SYNC 1.5, 12). */
class PaywallWithoutPuzzleTest {
    private fun words(vararg codes: String, english: Boolean = false) =
        PaywallText.Words(codes.map { Languages.of(it)!! to 500 }, english)

    @Test fun noPuzzleIsPromisedWithoutOne() {
        for (codes in listOf(arrayOf("ru"), arrayOf("ar"), arrayOf("ru", "ar"))) {
            val words = words(*codes)
            val lines = (PaywallText.day3Free(words) + PaywallText.day3Pro(words)).toMutableList()
            for (trigger in listOf(PaywallTrigger.BASE, PaywallTrigger.DAY3, PaywallTrigger.GARDEN, PaywallTrigger.ROTATION, PaywallTrigger.MISTAKES)) {
                val bullets = PaywallText.bullets(trigger, words)
                assertEquals(bullets.size, bullets.toSet().size)
                assertEquals(if (trigger == PaywallTrigger.MISTAKES) 4 else 3, bullets.size)
                lines += bullets
            }
            lines += PaywallText.profileLine(codes.map { Languages.of(it)!! })
            assertFalse(words.hasPuzzle)
            assertTrue(lines.toString(), lines.none { it.contains("ulmaca") })
        }
    }

    /** SYNC 1.5, 14: the same order as iOS for someone who does not learn English. */
    @Test fun theTriggerLineComesFirstWithoutEnglish() {
        val daily = "Günde 24'e kadar yeni kelime"
        for (codes in listOf(arrayOf("es"), arrayOf("ru"))) {
            val words = words(*codes)
            val all = PaywallText.bullets(PaywallTrigger.BASE, words)
            assertEquals(daily, all[1])
            assertEquals(listOf(daily, all[0], all[2]), PaywallText.bullets(PaywallTrigger.ROTATION, words))
            assertEquals(listOf(all[2], all[0], all[1]), PaywallText.bullets(PaywallTrigger.ARCHIVE, words))
            assertEquals(listOf("Zorlandığın kelimelerin hepsini tekrar et") + all, PaywallText.bullets(PaywallTrigger.MISTAKES, words))
            assertEquals("Gece ve Sonbahar bahçe temaları", PaywallText.bullets(PaywallTrigger.GARDEN, words).first())
            assertEquals(all, PaywallText.bullets(PaywallTrigger.LISTS, words))
        }
    }

    @Test fun aPuzzleLanguageKeepsItsLines() {
        assertTrue(words("es").hasPuzzle)
        assertTrue(words("ru", "fr").hasPuzzle)
        assertTrue(words("ar", english = true).hasPuzzle)
        assertTrue("Bulmaca arşivinin tamamı" in PaywallText.bullets(PaywallTrigger.BASE, words("es")))
        assertTrue("Günün Bulmacası" in PaywallText.day3Free(words("es")))
        assertTrue("sana özel bulmaca" in PaywallText.profileLine(listOf(Languages.english, Languages.arabic)))
        assertTrue("sana özel bulmaca" in PaywallText.profileLine(listOf(Languages.of("ru")!!, Languages.of("fr")!!)))
    }
}
