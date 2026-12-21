package com.creative.tools.rest.dto

/**
 * One Wi-Fi network in range.
 */
data class WifiNetworkDto(
    val ssid: String? = null,
    val bssid: String? = null,
    val encryption: String? = null,
    val frequency: Float? = null,
    val wps_availability: Boolean? = null,
    val signal_strength: Int? = null,
    val num_wifi_channels: Int? = null,
    val channel_width: Int? = null,
    val is_subscriber_ssid: Boolean? = null,
    val ssid_ip: String? = null
)