package com.creative.tools.rest.dto.response

/** Channel congestion and neighbouring networks. `{}` when no SSIDs submitted. */
data class NetworkCongestionDto(
    val user_connection: UserConnectionDto? = null,
    val environment: CongestionEnvironmentDto? = null,
)

/**
 * The subscriber's own connection.
 *
 * [num_phone_wifi_channel] is the COUNT of congestion entries, not a channel
 * number — the actual channel is [phone_wifi_channel].
 */
data class UserConnectionDto(
    val phone_wifi_frequency: Double? = null,
    val num_phone_wifi_channel: Long? = null,
    val num_networks_on_channel: Long? = null,
    val phone_wifi_channel: Long? = null,
)

/** [surrounding_wifi_networks] excludes the subscriber's own SSID. */
data class CongestionEnvironmentDto(
    val channel_congestion: List<ChannelCongestionDto>? = null,
    val surrounding_wifi_networks: List<WifiNetworkResultDto>? = null,
)

/**
 * Congestion on one channel.
 *
 * [index] is a STRING, not an int. The request-side `CongestionDto.index` is
 * `Int?` — these types are not interchangeable.
 */
data class ChannelCongestionDto(
    val index: String? = null,
    val num_networks: Long? = null,
)
