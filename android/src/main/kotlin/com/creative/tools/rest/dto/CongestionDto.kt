package com.creative.tools.rest.dto

/**
 * How many Wi-Fi networks share one channel.
 */
data class CongestionDto(
    val index: Int? = null,
    val num_networks: Int? = null
)