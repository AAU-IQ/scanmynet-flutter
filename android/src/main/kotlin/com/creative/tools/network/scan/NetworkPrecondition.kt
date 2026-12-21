package com.creative.tools.network.scan

import io.reactivex.rxjava3.core.Scheduler
import io.reactivex.rxjava3.core.Single
import io.reactivex.rxjava3.schedulers.Schedulers
import java.util.concurrent.TimeUnit

/**
 * Why a scan was refused before it started.
 *
 * Both reasons have the same customer-facing fix (connect to your Al-Watani Wi-Fi), so a host app
 * can show [ScanPreconditionException.message] as is; the distinction is for logging and analytics.
 */
enum class PreconditionFailure {
    /** The device's active network is not Wi-Fi (typically 4G). */
    NOT_ON_WIFI,

    /** The device is on Wi-Fi, but the backend says that Wi-Fi is not an Al-Watani network. */
    NOT_AL_WATANI,
}

/**
 * Thrown from [NetworkScan.scan] when the device is not on an Al-Watani Wi-Fi network.
 *
 * It is delivered through the scan's `onError`, before any scan step runs, so nothing is measured
 * and nothing is submitted. Previously such a scan started anyway and hung or produced empty data.
 */
class ScanPreconditionException(val failure: PreconditionFailure) : Exception(CUSTOMER_MESSAGE) {
    private companion object {
        const val CUSTOMER_MESSAGE =
            "You are not connected to Al-Watani network. " +
                "Please connect to your Al-Watani Wi-Fi network and run the test again."
    }
}

/** What the backend said about the caller's network. `null` means it could not tell. */
internal data class NetworkVerdict(val alWatani: Boolean?)

internal sealed class PreconditionResult {
    object Allowed : PreconditionResult()
    data class Blocked(val failure: PreconditionFailure) : PreconditionResult()
}

internal const val SERVER_CHECK_TIMEOUT_SECONDS = 5L

internal object NetworkPrecondition {

    /**
     * The whole policy. A scan is refused only on positive evidence: the device is not on Wi-Fi, or
     * the backend said outright that this is not an Al-Watani network. An unsure backend
     * (`serverSaysAlWatani == null`) lets the scan through, so a customer is never turned away
     * because of our own outage or because the backend has not been configured yet.
     */
    fun evaluate(onWifi: Boolean, serverSaysAlWatani: Boolean?): PreconditionResult = when {
        !onWifi -> PreconditionResult.Blocked(PreconditionFailure.NOT_ON_WIFI)
        serverSaysAlWatani == false -> PreconditionResult.Blocked(PreconditionFailure.NOT_AL_WATANI)
        else -> PreconditionResult.Allowed
    }
}

/**
 * Runs the checks that must pass before a scan starts and completes with [Unit], or errors with
 * [ScanPreconditionException].
 *
 * Fails open everywhere we are merely unsure: a wifi check that throws, a backend that errors, and a
 * backend that does not answer within [timeoutSeconds] all let the scan proceed. The backend is not
 * asked at all when the device is not on Wi-Fi.
 */
internal fun checkNetworkPrecondition(
    isOnWifi: () -> Boolean,
    askServer: () -> Single<NetworkVerdict>,
    timeoutSeconds: Long = SERVER_CHECK_TIMEOUT_SECONDS,
    scheduler: Scheduler = Schedulers.computation(),
): Single<Unit> =
    Single.fromCallable { isOnWifi() }
        .onErrorReturnItem(true)
        .flatMap { onWifi ->
            val verdict: Single<NetworkVerdict> =
                if (onWifi) {
                    Single.defer { askServer() }
                        .timeout(timeoutSeconds, TimeUnit.SECONDS, scheduler)
                        .onErrorReturnItem(NetworkVerdict(alWatani = null))
                } else {
                    Single.just(NetworkVerdict(alWatani = null))
                }
            verdict.map { NetworkPrecondition.evaluate(onWifi, it.alWatani) }
        }
        .flatMap { result ->
            when (result) {
                PreconditionResult.Allowed -> Single.just(Unit)
                is PreconditionResult.Blocked -> Single.error(ScanPreconditionException(result.failure))
            }
        }
