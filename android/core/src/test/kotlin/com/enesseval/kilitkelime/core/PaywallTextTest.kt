package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.model.Languages
import com.enesseval.kilitkelime.core.model.PaywallText
import com.enesseval.kilitkelime.core.model.PaywallText.Plan
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/V1_5_PLAN.md §5. */
class PaywallTextTest {
    private val german = PaywallText.Words(listOf(Languages.german to 575))
    private val none = PaywallText.Words()
    private val two = PaywallText.Words(listOf(Languages.german to 575, Languages.german.copy(code = "xx", name = "Uydurmaca") to 25))

    @Test fun theNewWordsNeedAnotherLanguage() {
        for (trigger in listOf(PaywallTrigger.BASE, PaywallTrigger.MOMENT, PaywallTrigger.LANGUAGE)) {
            assertEquals("Telefonuna baktıkça öğren", PaywallText.headline(trigger, german))
            assertEquals("İngilizce ücretsiz. Pro ile Almanca da açılır.", PaywallText.subtitle(trigger, german))
            assertEquals("İngilizce ücretsiz. Pro ile diğer diller de tamamen açılır.", PaywallText.subtitle(trigger, two))
            assertEquals("İlk 100 kelime ücretsiz. Pro ile hepsi açılır.", PaywallText.subtitle(trigger, german.copy(english = false)))
        }
        assertEquals("Kilit Kelime Pro", PaywallText.headline(PaywallTrigger.BASE, none))
        assertNull(PaywallText.subtitle(PaywallTrigger.BASE, none))
        assertEquals("Bahçe temaları", PaywallText.headline(PaywallTrigger.GARDEN, german))
        assertNull(PaywallText.subtitle(PaywallTrigger.LISTS, german))
    }

    @Test fun theReasonGoesFirstAndThereAreAtMostFour() {
        assertEquals(
            listOf("Almanca 575 kelime (ilk 100 ücretsiz)", "Günde 24'e kadar yeni kelime", "Sınırsız kendi listen ve bulmaca arşivi"),
            PaywallText.bullets(PaywallTrigger.BASE, german),
        )
        assertEquals("2 dil daha, her birinde ilk 100 kelime ücretsiz", PaywallText.bullets(PaywallTrigger.BASE, two).first())
        assertEquals("2 dilde 600 kelimenin tamamı", PaywallText.bullets(PaywallTrigger.BASE, two.copy(english = false)).first())
        for (trigger in PaywallTrigger.entries) {
            assertTrue(PaywallText.bullets(trigger, german).size in 3..4)
            assertTrue(PaywallText.bullets(trigger, none).none { "Almanca" in it || "dil daha" in it })
        }
        assertEquals("Gece ve Sonbahar bahçe temaları", PaywallText.bullets(PaywallTrigger.GARDEN, german).first())
        assertEquals("Günde 24'e kadar yeni kelime", PaywallText.bullets(PaywallTrigger.ROTATION, german).first())
    }

    @Test fun theLineUnderTheButtonFollowsThePlan() {
        assertEquals("7 gün ücretsiz, sonra yılda ₺1", PaywallText.billing(Plan.ANNUAL, "₺1", true))
        assertEquals("Yılda ₺1, istediğin zaman iptal", PaywallText.billing(Plan.ANNUAL, "₺1", false))
        assertEquals("Ayda ₺1, istediğin zaman iptal", PaywallText.billing(Plan.MONTHLY, "₺1", true))
        assertEquals("Tek ödeme, abonelik değil", PaywallText.billing(Plan.LIFETIME, "₺1", true))
    }
}
