package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.model.PaywallSignals
import com.enesseval.kilitkelime.core.model.PaywallTrigger
import org.junit.Assert.assertEquals
import org.junit.Test

class PaywallSignalsTest {
    @Test fun everyTriggerSendsItsOwnNameAsSource() {
        val expected = listOf("moment", "archive", "personalPuzzle", "examPlan", "lists", "share", "discover", "rotation", "base", "trialEnded", "garden", "mistakes", "newyear", "ydsplan", "afterExam", "language")
        assertEquals(expected.sorted(), PaywallTrigger.entries.map { PaywallSignals.shown(it).getValue("source") }.sorted())
        PaywallTrigger.entries.forEach { assertEquals(mapOf("source" to it.raw), PaywallSignals.shown(it)) }
    }

    @Test fun purchaseCarriesKindAndProduct() {
        assertEquals(mapOf("kind" to "trial", "product" to "pro.yearly", "source" to "trialEnded"), PaywallSignals.purchase(true, "pro.yearly:p1y", PaywallTrigger.TRIAL_ENDED))
        assertEquals(mapOf("kind" to "paid", "product" to "pro.lifetime", "source" to "base"), PaywallSignals.purchase(false, "pro.lifetime", PaywallTrigger.BASE))
        assertEquals(mapOf("product" to "pro.yearly", "source" to "lists", "reason" to "StoreProblemError"), PaywallSignals.attempt("pro.yearly:p1y", PaywallTrigger.LISTS, "StoreProblemError"))
    }
}
