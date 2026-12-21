package com.creative.tools.network.scan

/**
 * The largest speed, in Mbps, the backend accepts in any speed field. A report carrying a larger one is
 * refused whole with HTTP 400 (`DiagnosticRanges.max_speed`).
 */
private const val MAX_PACKAGE_SPEED_MBPS = 100_000.0

/**
 * The customer's package speed as it will be sent, or `null` to send none.
 *
 * Drops a value that cannot be a speed: zero or negative (an app that does not know the package speed
 * naturally passes 0), NaN and infinity (Gson refuses to write them), and anything the backend would
 * refuse the whole report for. The scan then goes out without a package speed and is rated on the
 * absolute bands, which is always better than losing it.
 */
internal fun sanitizePackageSpeed(mbps: Double?): Double? =
    mbps?.takeIf { it.isFinite() && it > 0.0 && it <= MAX_PACKAGE_SPEED_MBPS }
