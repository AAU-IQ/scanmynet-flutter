package com.creative.tools.network.scan.callbacks

import com.creative.tools.network.scan.models.NetworkScanResult

/**
 * Interface definition for a callback to be invoked after successful or failed report submission
 */
fun interface ResultCallback {

    /**
     * Invoked after report submission
     *
     * @param networkScanResult Wraps the report submission result
     */
    fun onResult(networkScanResult: NetworkScanResult)
}