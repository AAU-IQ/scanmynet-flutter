package com.creative.tools.rest.dto

/**
 * One hop of a traceroute.
 */
data class RouteDto(
    val dns_ip: String? = null,
    val dns_name: String? = null,
    val rtt_values: List<Int>? = null
)