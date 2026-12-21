package com.creative.tools.rest.dto.response

/**
 * Subscriber key, public IP and resolved geo.
 *
 * `last_known_public_ip_details` keys are CAPITALISED (`Country`, `Region`,
 * `ISP`) and do not follow the snake_case of the rest of the payload. It is
 * held as a raw map so no key transformation is applied; individual keys may
 * be missing rather than null, and the map is `{}` when geo did not resolve.
 */
data class CustomerDetailsDto(
    val key: String? = null,
    val last_known_public_ip: String? = null,
    val last_known_public_ip_details: Map<String, String>? = null,
)
