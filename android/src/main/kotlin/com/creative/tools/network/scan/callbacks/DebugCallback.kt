package com.creative.tools.network.scan.callbacks

import com.creative.tools.network.scan.NetworkScan
import com.creative.tools.rest.dto.ReportParamDto

/**
 * Interface definition for a callback to be invoked at the end of the [NetworkScan] test
 * regardless of any error/s that might have happened during execution
 */
fun interface DebugCallback {
    /**
     * Invoked at the end of the [NetworkScan.scan]. This callback provides thw whole report
     * submitted to backend
     *
     * @param reportParamDto report submitted to backend. See [ResultCallback] for a result or error
     * that might have occurred during report submission
     */
    fun onResult(reportParamDto: ReportParamDto)
}