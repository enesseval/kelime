package com.enesseval.kilitkelime.core.dates

import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId

/**
 * Source of "now" and of the time zone used to turn it into local days.
 *
 * Everything that needs the current time takes an [AppClock], so tests can cross midnight and
 * DST boundaries. Port of `AppClock.swift`.
 */
class AppClock(
    private val nowProvider: () -> Instant,
    private val zoneProvider: () -> ZoneId,
) {
    val now: Instant get() = nowProvider()
    val zone: ZoneId get() = zoneProvider()
    val today: LocalDate get() = LocalDates.of(now, zone)

    companion object {
        /**
         * Days the app's clock runs ahead of the device's. Always 0 in a release build; the debug-only
         * "Geliştirici" section sets it (docs/V1_4_PLAN.md §8) so trial, thirst, study days, streak and
         * review times can be tried without changing the phone's date.
         */
        @Volatile var debugOffsetDays: Long = 0

        /** The device clock (plus [debugOffsetDays]) and its current time zone, re-read on every call. */
        val system = AppClock({ Instant.now().plusSeconds(debugOffsetDays * 86_400L) }, { ZoneId.systemDefault() })

        /** A clock frozen at [instant] in [zone]. For tests and previews. */
        fun fixed(instant: Instant, zone: ZoneId) = AppClock({ instant }, { zone })
    }
}
