package com.creative.tools.rest.dto.response

/** Router usage counters observed during the scan, in Mbps. */
data class RouterUsageDto(
    val network_usage_down: Double? = null,
    val network_usage_up: Double? = null,
)
