package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.model.PaywallText
import com.enesseval.kilitkelime.core.model.PaywallText.Plan
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/V1_5_PLAN.md §5. */
class PaywallTextTest {
    @Test fun theNewWordsNeedGerman() {
        for (trigger in listOf(PaywallTrigger.BASE, PaywallTrigger.MOMENT, PaywallTrigger.GERMAN)) {
            assertEquals("Telefonuna baktıkça öğren", PaywallText.headline(trigger, 575))
            assertEquals("İngilizce ücretsiz. Pro ile Almanca da açılır.", PaywallText.germanSubtitle(trigger, 575))
        }
        assertEquals("Kilit Kelime Pro", PaywallText.headline(PaywallTrigger.BASE, 0))
        assertNull(PaywallText.germanSubtitle(PaywallTrigger.BASE, 0))
        assertEquals("Bahçe temaları", PaywallText.headline(PaywallTrigger.GARDEN, 575))
        assertNull(PaywallText.germanSubtitle(PaywallTrigger.LISTS, 575))
    }

    @Test fun theReasonGoesFirstAndThereAreAtMostFour() {
        assertEquals(
            listOf("Almanca 575 kelime (ilk 100 ücretsiz)", "Günde 24'e kadar yeni kelime", "Sınırsız kendi listen ve bulmaca arşivi"),
            PaywallText.bullets(PaywallTrigger.BASE, 575),
        )
        for (trigger in PaywallTrigger.entries) {
            assertTrue(PaywallText.bullets(trigger, 575).size in 3..4)
            assertTrue(PaywallText.bullets(trigger, 0).none { "Almanca" in it })
        }
        assertEquals("Gece ve Sonbahar bahçe temaları", PaywallText.bullets(PaywallTrigger.GARDEN, 575).first())
        assertEquals("Günde 24'e kadar yeni kelime", PaywallText.bullets(PaywallTrigger.ROTATION, 575).first())
    }

    @Test fun theLineUnderTheButtonFollowsThePlan() {
        assertEquals("7 gün ücretsiz, sonra yılda ₺1", PaywallText.billing(Plan.ANNUAL, "₺1", true))
        assertEquals("Yılda ₺1, istediğin zaman iptal", PaywallText.billing(Plan.ANNUAL, "₺1", false))
        assertEquals("Ayda ₺1, istediğin zaman iptal", PaywallText.billing(Plan.MONTHLY, "₺1", true))
        assertEquals("Tek ödeme, abonelik değil", PaywallText.billing(Plan.LIFETIME, "₺1", true))
    }
}
