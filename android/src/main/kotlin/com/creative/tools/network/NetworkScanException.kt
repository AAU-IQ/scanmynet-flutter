package com.creative.tools.network

import com.creative.tools.network.scan.NetworkScan

/**
 * Wraps any [Exception]s thrown during [NetworkScan] tests execution
 */
class NetworkScanException : Throwable {
    constructor(cause: Throwable?) : super(cause)
    constructor(message: String?) : super(message)
}