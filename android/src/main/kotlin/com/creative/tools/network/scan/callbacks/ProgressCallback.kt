package com.creative.tools.network.scan.callbacks

import com.creative.tools.network.scan.NetworkScan
import com.creative.tools.network.scan.models.NetworkScanProgress

/**
 * Interface definition for a callback to be invoked after every completed step of
 * [NetworkScan.scan] to enable progress tracking by the scan consumer
 */
fun interface ProgressCallback {

    /**
     * Invoked after every completed step of [NetworkScan.scan]
     *
     * @param networkScanProgress current [NetworkScan.scan] progress result
     */
    fun onProgress(networkScanProgress: NetworkScanProgress)
}