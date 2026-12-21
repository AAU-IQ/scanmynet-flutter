package com.creative.tools.rest.dto

/**
 * One port checked by the connectivity test.
 */
data class PortDto(
    val port: Int? = null,
    val port_type: String? = null,
    val description: String? = null,
    val port_status: Boolean? = null
)