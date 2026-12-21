package com.creative.tools.rest.dto.response

/** Raw traceroute, passed through unmodified from the request. */
data class TracerouteResultDto(
    val dns_destination_ip: String? = null,
    val hops: List<TracerouteHopDto>? = null,
)

/** [rtt_values] are integers in milliseconds. [dns_name] is nullable. */
data class TracerouteHopDto(
    val dns_ip: String? = null,
    val dns_name: String? = null,
    val rtt_values: List<Long>? = null,
)
