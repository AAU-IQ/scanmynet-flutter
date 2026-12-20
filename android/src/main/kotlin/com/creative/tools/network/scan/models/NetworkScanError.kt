package com.creative.tools.network.scan.models

import com.creative.tools.network.scan.NetworkScan

/**
 * Wraps any errors thrown during any of the [NetworkScan] test execution
 */
data class NetworkScanError internal constructor(
    /**
     * Step of [NetworkScan] tests execution on which the error occurred
     */
    val test: NetworkScanStep,
    /**
     * Specific error that occurred
     */
    val error: Throwable? = null
)