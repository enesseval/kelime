package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.model.PriceLoad
import com.enesseval.kilitkelime.core.model.PriceLoad.Button
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class PriceLoadTest {
    @Test
    fun buttonStates() {
        assertEquals(Button.LOADING, PriceLoad.button(hasSelected = false, hasAny = false, failed = false))
        assertEquals(Button.RETRY, PriceLoad.button(hasSelected = false, hasAny = false, failed = true))
        assertEquals(Button.READY, PriceLoad.button(hasSelected = true, hasAny = true, failed = false))
        // Only the chosen plan's price is missing.
        assertEquals(Button.MISSING, PriceLoad.button(hasSelected = false, hasAny = true, failed = false))
    }

    @Test
    fun timeoutCountsAsFailedAndALateAnswerIsStillTaken() {
        assertEquals(15_000L, PriceLoad.TIMEOUT_MS)
        val loading = PriceLoad.State().start()
        val late = loading.timedOut(loading.attempt)
        assertEquals(PriceLoad.TIMEOUT, late.failure)
        assertEquals(false, late.loading)
        assertNull(late.succeeded().failure)
    }

    @Test
    fun anOldRequestCannotFailTheNewOne() {
        val first = PriceLoad.State().start()
        val second = first.timedOut(first.attempt).start()
        assertEquals(second, second.failed(first.attempt, PriceLoad.NETWORK))
        assertEquals(second, second.timedOut(first.attempt))
        assertEquals(PriceLoad.NETWORK, second.failed(second.attempt, PriceLoad.NETWORK).failure)
    }

    @Test
    fun reasons() {
        assertEquals("network", PriceLoad.reason("NetworkError"))
        assertEquals("network", PriceLoad.reason("OfflineConnectionError"))
        assertEquals("other", PriceLoad.reason("StoreProblemError"))
        assertEquals("other", PriceLoad.reason(null))
    }

    @Test
    fun theSignalGoesOnceForOneOpening() {
        assertNull(PriceLoad.toReport(null, sent = false))
        assertEquals("timeout", PriceLoad.toReport("timeout", sent = false))
        assertNull(PriceLoad.toReport("network", sent = true))
    }
}
