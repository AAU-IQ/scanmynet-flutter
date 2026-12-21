package com.creative.tools.rest.dto

/**
 * Whether one service could be reached.
 */
data class ServerConnectivityDto(
    val name: String? = null,
    val server_status: Boolean? = null
)