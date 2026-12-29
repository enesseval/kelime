package com.enesseval.kilitkelime.core.model

/** The store's prices on the Pro pages (docs/SYNC.md, 1.5 düzeltmeleri). */
object PriceLoad {
    /** A load that has not answered by then counts as failed; a later answer is still taken. */
    const val TIMEOUT_MS = 15_000L

    const val NETWORK = "network"
    const val TIMEOUT = "timeout"
    const val EMPTY = "empty"
    const val OTHER = "other"

    /** MISSING: other plans have a price, the chosen one does not. */
    enum class Button { READY, MISSING, LOADING, RETRY }

    fun button(hasSelected: Boolean, hasAny: Boolean, failed: Boolean): Button = when {
        hasSelected -> Button.READY
        hasAny -> Button.MISSING
        failed -> Button.RETRY
        else -> Button.LOADING
    }

    /** `paywall.pricesFailed` `reason` from the store SDK's error code name. */
    fun reason(errorCode: String?): String =
        if (errorCode == "NetworkError" || errorCode == "OfflineConnectionError") NETWORK else OTHER

    /**
     * The state of loading. [attempt] tells an old request from the current one: its failure changes
     * nothing, its prices are still good.
     */
    data class State(val attempt: Int = 0, val loading: Boolean = false, val failure: String? = null) {
        fun start() = State(attempt + 1, loading = true)

        fun timedOut(of: Int) = if (of == attempt && loading) copy(loading = false, failure = TIMEOUT) else this

        fun failed(of: Int, reason: String) = if (of == attempt) copy(loading = false, failure = reason) else this

        fun succeeded() = copy(loading = false, failure = null)
    }

    /** The reason to send, at most once for one opening of the page. */
    fun toReport(failure: String?, sent: Boolean): String? = if (sent) null else failure
}
