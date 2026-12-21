package com.creative.tools.network.scan.models

import com.creative.tools.network.scan.NetworkScan

/**
 * Wraps [NetworkScan] execution current progress
 */
data class NetworkScanProgress internal constructor(
    /**
     * Percent of tests completed up to [currentStep]
     */
    val percent: Float = 0f,
    /**
     * Completed step at which this progress was delivered
     */
    val currentStep: NetworkScanStep,
    /**
     * Next step to run after [currentStep]
     */
    val nextStep: NetworkScanStep,
    /**
     * Execution duration of [currentStep]
     */
    val duration: Long = 0,
    /**
     * Why [currentStep] ran but had nothing to report, in English. Null when it reported.
     * It is not a failure: no step error comes with it.
     */
    val skippedReason: String? = null,
)