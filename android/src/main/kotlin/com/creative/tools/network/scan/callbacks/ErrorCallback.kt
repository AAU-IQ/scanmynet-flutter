package com.creative.tools.network.scan.callbacks

import com.creative.tools.network.scan.NetworkScan
import com.creative.tools.network.scan.models.NetworkScanError


/**
 * Interface definition for a callback to be invoked at any step of the [NetworkScan.scan]
 */
fun interface ErrorCallback {

    /**
     * May be invoked at any step of the [NetworkScan.scan] if a running test fails
     *
     * @param networkScanError specific error that occurred during the execution of a single test
     */
    fun onError(networkScanError: NetworkScanError)
}