package com.enesseval.kilitkelime.core.review

/**
 * When the lock-screen measurement signals go out (docs/SYNC.md, 2026-12-14). Only decides and records;
 * the app supplies the persistent [Store], the sender and the local day (`YYYY-MM-DD`).
 */
class LockMetrics(
    private val store: Store,
    private val send: (name: String, parameters: Map<String, String>) -> Unit,
    private val today: () -> String,
) {
    /** Must outlive the process: the once-a-day limits are read back from here. */
    interface Store {
        fun get(key: String): String?
        fun put(key: String, value: String)
    }

    /** The wallpaper toggle was turned on: `wallpaper.enabled` waits for the first successful write. */
    @Synchronized
    fun turnedOn() = store.put(PENDING, YES)

    @Synchronized
    fun turnedOff() {
        store.put(PENDING, NO)
        send("wallpaper.disabled", emptyMap())
    }

    @Synchronized
    fun writeSucceeded() {
        store.put(LAST_WRITE, "ok")
        // Someone whose toggle was already on before this version has nothing pending.
        if (store.get(PENDING) != YES) return
        store.put(PENDING, NO)
        send("wallpaper.enabled", emptyMap())
    }

    @Synchronized
    fun writeFailed(reason: Failure) {
        store.put(LAST_WRITE, "failed")
        if (onceToday(FAILED_DAY)) send("wallpaper.failed", mapOf("reason" to reason.raw))
    }

    /**
     * `lock.state`, once per local day. [writtenBefore] stands in for the last write when none has been
     * recorded yet (a wallpaper set by an earlier version).
     */
    @Synchronized
    fun state(state: State, writtenBefore: Boolean) {
        if (!onceToday(STATE_DAY)) return
        send(
            "lock.state",
            mapOf(
                "wallpaper" to state.wallpaper,
                "lastWrite" to (store.get(LAST_WRITE) ?: if (writtenBefore) "ok" else "none"),
                "notification" to onOff(state.notification),
                "widget" to onOff(state.widget),
                "tile" to (store.get(TILE) ?: "unknown"),
            ),
        )
    }

    /** The system told us the tile is in the panel, or was taken out of it. */
    @Synchronized
    fun tileSeen(added: Boolean) = store.put(TILE, onOff(added))

    /** Answer to the in-app "add tile" request: [added] covers "added" and "already there". */
    @Synchronized
    fun tileRequestAnswered(added: Boolean) {
        if (!added) return
        tileSeen(true)
        send("Usage.tileAdded", emptyMap())
    }

    private fun onceToday(key: String): Boolean {
        val day = today()
        if (store.get(key) == day) return false
        store.put(key, day)
        return true
    }

    enum class Failure(val raw: String) { UNSUPPORTED("unsupported"), NOT_ALLOWED("notAllowed"), ERROR("error") }

    /** [wallpaper] is `on`, `off` or `unsupported`. */
    data class State(val wallpaper: String, val notification: Boolean, val widget: Boolean)

    private fun onOff(value: Boolean) = if (value) "on" else "off"

    private companion object {
        const val PENDING = "wallpaper.pending"
        const val LAST_WRITE = "wallpaper.lastWrite"
        const val FAILED_DAY = "wallpaper.failedDay"
        const val STATE_DAY = "state.day"
        const val TILE = "tile"
        const val YES = "1"
        const val NO = "0"
    }
}
