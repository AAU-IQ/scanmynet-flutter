package com.creative.tools.rest.dto.response

/**
 * A device discovered on the LAN.
 *
 * [average_ping_time] is `0` (not null) when [ping_values] is empty.
 * [connection_quality_color] is the server's rating: the worse of packet loss and
 * [average_ping_time]. The ping counts only for a real ping series ([num_packets_sent] > 1);
 * a device found only by the TCP sweep carries one connect time and is rated on loss alone.
 * [device_details] is ABSENT — not null — when device recognition did not run.
 *
 * This is a RESPONSE type and is deliberately separate from the request-side
 * `LocalDeviceDto`, which lacks [average_ping_time],
 * [connection_quality_color], [device_details] and [is_subscriber_router].
 */
data class LocalConnectedDeviceDto(
    val device_name: String? = null,
    val device_ip: String? = null,
    val device_mac_address: String? = null,
    val manufacturer: String? = null,
    val packets_dropped: Double? = null,
    val num_packets_sent: Long? = null,
    val ping_values: List<Double>? = null,
    val is_subscriber_phone: Boolean? = null,
    val average_ping_time: Double? = null,
    val connection_quality_color: QualityColorDto? = null,
    val is_subscriber_router: Boolean? = null,
    val device_details: DeviceRecognitionDto? = null,
)

/**
 * A genuine `{quality, color}` struct.
 *
 * Not to be confused with `InternetSpeedDto.connection_quality`, which is a
 * single-entry map keyed by the label.
 */
data class QualityColorDto(
    val quality: String? = null,
    val color: String? = null,
)

/**
 * Third-party (Fing) device recognition.
 *
 * [recognition] is an open payload whose contents are not contractual — it is
 * held as a raw map and decoded defensively by consumers. Two gotchas:
 * - Keys are hyphenated (e.g. `mac-vendor`, `type-id`, `os-name`), not
 *   snake_case — unlike the capitalised keys on `CustomerDetailsDto`.
 * - Since the value type is `Any?`, Gson binds every JSON number to `Double`
 *   (e.g. an integer-valued key arrives as `0.0`, not `0`).
 */
data class DeviceRecognitionDto(
    val mac: String? = null,
    val recognition: Map<String, Any?>? = null,
)
