package com.creative.tools.rest.dto.response

/**
 * Scan run metadata. [duration] is in seconds.
 *
 * When either GPS field is null the backend emits a `missing_location` alert.
 */
data class SdkDetailsDto(
    val start: String? = null,
    val duration: Long? = null,
    val platform: String? = null,
    val app: String? = null,
    val route_this_sdk: String? = null,
    val user_public_up_address: String? = null,
    val gps_latitude: Double? = null,
    val gps_longitude: Double? = null,
)
