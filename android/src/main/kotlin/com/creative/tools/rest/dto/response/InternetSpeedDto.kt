package com.creative.tools.rest.dto.response

/**
 * Speed test results.
 *
 * [connection_quality] is a SINGLE-ENTRY MAP keyed by the quality label —
 * `{"poor": "red"}`, `{"moderate": "yellow"}` or `{"good": "green"}` — and is
 * `{}` when [network_speed_down] is null. It is NOT a `{quality, color}`
 * struct; that shape is [QualityColorDto], used elsewhere in the payload.
 *
 * The backend rates the download speed, not the SDK: Good above 30 Mbps, Moderate 15 to 30,
 * Poor below 15 -- or, when the app set a package speed, by the share of it delivered (Good from 80%,
 * Moderate from 50%). A report stored earlier keeps the label it was given.
 */
data class InternetSpeedDto(
    val network_speed_down: Double? = null,
    val network_speed_up: Double? = null,
    val current_negotiated_link_speed: Double? = null,
    val maximum_link_supported_by_phone: String? = null,
    val network_speed_up_segments: List<Double>? = null,
    val network_speed_down_segments: List<Double>? = null,
    val connection_quality: Map<String, String>? = null,
)
