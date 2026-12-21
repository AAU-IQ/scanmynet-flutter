package com.creative.tools.network.scan.models

import com.creative.tools.network.scan.NetworkScan
import com.creative.tools.rest.dto.ReportParamDto

/**
 * Enum describing report submission status
 */
enum class NetworkScanResultStatus {
    ERROR_SUBMISSION_FAILED,
    SUCCESS
}

/**
 * Wraps [NetworkScanResultStatus] and complete [NetworkScan.scan] execution duration
 */
data class NetworkScanResult internal constructor(
    /**
     * Result of [ReportParamDto] submission
     */
    val status: NetworkScanResultStatus,
    /**
     * Duration of the complete [NetworkScan.scan] execution duration
     */
    val duration: Long
)