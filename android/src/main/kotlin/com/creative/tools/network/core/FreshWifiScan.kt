package com.creative.tools.network.core

/**
 * The Wi-Fi networks in range, asking the OS for a scan when it has none to give.
 *
 * Android only hands out the list from its last scan, and that list is often empty: after a
 * reboot, after Wi-Fi was switched off and on, or when no app asked for a scan for a while. The
 * congestion step then failed with "no Wi-Fi scan results from the OS". So an empty list requests
 * one scan and waits for its results, for as long as [waitMs].
 *
 * It does not ask again for [quietMs] after a request: the core reads the list for two steps of
 * the same network scan, and a second request would double the wait and use up the few scans
 * Android allows an app (four in two minutes). A refused request returns the empty list at once.
 */
internal class FreshWifiScan<T>(
    private val saved: () -> List<T>,
    private val requestScan: () -> Boolean,
    private val waitMs: Long = 8_000,
    private val pollMs: Long = 500,
    private val quietMs: Long = 30_000,
    private val now: () -> Long = System::currentTimeMillis,
    private val pause: (Long) -> Unit = Thread::sleep,
) {
    private var askedAt: Long? = null

    @Synchronized
    fun results(): List<T> {
        saved().ifEmpty { null }?.let { return it }
        if (askedAt?.let { now() - it < quietMs } == true) return emptyList()
        askedAt = now()
        if (!requestScan()) return emptyList()

        var waitedMs = 0L
        while (waitedMs < waitMs) {
            pause(pollMs)
            waitedMs += pollMs
            saved().ifEmpty { null }?.let { return it }
        }
        return emptyList()
    }
}
