package com.creative.tools.rest.dto

/**
 * The ping result of one host.
 */
data class DnsPingResultDto(
    val dns_name: String? = null,
    val dns_ip: String? = null,
    val packets_dropped: Int? = null,
    val num_packets_sent: Int? = null,
    val ping_values: ArrayList<Float>? = null
)