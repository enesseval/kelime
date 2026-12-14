package com.enesseval.kilitkelime.core

import com.enesseval.kilitkelime.core.review.LockMetrics
import org.junit.Assert.assertEquals
import org.junit.Test

class LockMetricsTest {
    private val saved = mutableMapOf<String, String>()
    private val sent = mutableListOf<Pair<String, Map<String, String>>>()
    private var day = "2026-12-14"

    /** A new instance each time stands for a new process: only the store carries over. */
    private fun metrics() = LockMetrics(
        object : LockMetrics.Store {
            override fun get(key: String) = saved[key]
            override fun put(key: String, value: String) { saved[key] = value }
        },
        { name, parameters -> sent += name to parameters },
        { day },
    )

    private val names get() = sent.map { it.first }
    private val on = LockMetrics.State("on", notification = false, widget = true)

    @Test
    fun enabledGoesAfterTheFirstSuccessfulWriteOnly() {
        metrics().turnedOn()
        assertEquals(emptyList<String>(), names)
        metrics().writeSucceeded()
        metrics().writeSucceeded()
        assertEquals(listOf("wallpaper.enabled"), names)
    }

    @Test
    fun failedWriteSendsTheReasonAndLeavesEnabledWaiting() {
        metrics().turnedOn()
        metrics().writeFailed(LockMetrics.Failure.NOT_ALLOWED)
        assertEquals(listOf("wallpaper.failed" to mapOf("reason" to "notAllowed")), sent)
        metrics().writeSucceeded()
        assertEquals(listOf("wallpaper.failed", "wallpaper.enabled"), names)
    }

    @Test
    fun turningOffSendsDisabledAndDropsTheWait() {
        metrics().turnedOn()
        metrics().turnedOff()
        metrics().writeSucceeded()
        assertEquals(listOf("wallpaper.disabled"), names)
    }

    @Test
    fun failedAndStateAreOncePerDayAcrossProcesses() {
        metrics().writeFailed(LockMetrics.Failure.ERROR)
        metrics().state(on, writtenBefore = true)
        metrics().writeFailed(LockMetrics.Failure.ERROR)
        metrics().state(on, writtenBefore = true)
        assertEquals(listOf("wallpaper.failed", "lock.state"), names)
        day = "2026-12-15"
        metrics().writeFailed(LockMetrics.Failure.ERROR)
        metrics().state(on, writtenBefore = true)
        assertEquals(listOf("wallpaper.failed", "lock.state", "wallpaper.failed", "lock.state"), names)
    }

    @Test
    fun updaterWithWallpaperAlreadyOnSendsOnlyTheState() {
        metrics().state(on, writtenBefore = true)
        metrics().writeSucceeded()
        assertEquals(
            listOf("lock.state" to mapOf("wallpaper" to "on", "lastWrite" to "ok", "notification" to "off", "widget" to "on", "tile" to "unknown")),
            sent,
        )
    }

    @Test
    fun stateReportsTheLastWriteAndTile() {
        metrics().tileSeen(false)
        metrics().writeFailed(LockMetrics.Failure.ERROR)
        metrics().state(LockMetrics.State("off", notification = true, widget = false), writtenBefore = false)
        assertEquals(
            mapOf("wallpaper" to "off", "lastWrite" to "failed", "notification" to "on", "widget" to "off", "tile" to "off"),
            sent.last().second,
        )
    }

    @Test
    fun refusedTileRequestSendsNothing() {
        metrics().tileRequestAnswered(false)
        assertEquals(emptyList<String>(), names)
        metrics().tileRequestAnswered(true)
        assertEquals(listOf("Usage.tileAdded"), names)
    }
}
