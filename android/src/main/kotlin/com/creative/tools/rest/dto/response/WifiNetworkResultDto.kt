package com.creative.tools.rest.dto.response

/**
 * A WiFi network — the subscriber's own (`user_wifi_network`, `{}` when it
 * could not be identified, typically location permission denied) or a
 * surrounding one, which additionally carries [is_subscriber_ssid].
 *
 * [frequency] is in GHz (e.g. `2.4`, `5.0`). [signal_strength] is dBm and
 * therefore negative.
 *
 * Separate from the request-side `WifiNetworkDto`, which has no
 * [current_channel].
 */
data class WifiNetworkResultDto(
    val ssid: String? = null,
    val ssid_ip: String? = null,
    val bssid: String? = null,
    val encryption: String? = null,
    val frequency: Double? = null,
    val wps_availability: Boolean? = null,
    val signal_strength: Long? = null,
    val num_wifi_channels: Long? = null,
    val channel_width: Long? = null,
    val current_channel: Long? = null,
    val is_subscriber_ssid: Boolean? = null,
)
