package com.creative.tools.rest.dto

/**
 * The traceroute to one host.
 */
data class TracerouteDto(
    val dns_destination_ip: String? = null,
    val hops: List<RouteDto>? = null
)