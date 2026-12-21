package com.creative.tools.rest.dto.response

/**
 * Per-DNS ping result.
 *
 * [layer_ranking] is the layer the portal's DNS config gives the server: `0` for the router (when a
 * router config exists), `1` or `2` as the admin set it, and `2` for a server with no config; a
 * config saved without a layer, or before layers were limited to 0-2, can give `3`. The agent
 * portal's diagram groups servers by it, and the backend leaves layer 1 out of its "poor connection
 * outside the home" action. It is not a local / external flag.
 * The entry with [is_subscriber_router] true is the subscriber's own router,
 * useful for separating in-home from outside-home quality.
 *
 * Separate from the request-side `DnsPingResultDto`, which lacks [jitter],
 * [average_ping_time], [layer_ranking] and [connection_quality_color].
 *
 * The status the customer sees, for a screen of your own: [ping_quality] and [packet_loss_quality] are
 * `excellent`, `good`, `moderate` or `poor`, or null when the backend cannot judge (a router that answered
 * nothing has no ping rating). [ping_quality_color] and [packet_loss_quality_color] are the colour of each
 * (`green` for excellent and good, `yellow` for moderate, `red` for poor, null with no rating).
 *
 * The ping is rated by the limits the provider sets in its dashboard for that server (the router uses the
 * `router` limits), so the same ping can be Good for one provider and Moderate for another; a server with no
 * limits is rated on fixed bands. Packet loss always uses the fixed bands. Show the rating and its colour as
 * given; do not recompute them from [average_ping_time].
 *
 * [connection_quality_color] is the provider's own threshold colour and is unchanged: it can differ from
 * [ping_quality_color] when the provider ranks the server by packet loss.
 */
data class DnsQualityDto(
    val dns_name: String? = null,
    val dns_ip: String? = null,
    val packets_dropped: Double? = null,
    val num_packets_sent: Long? = null,
    val ping_values: List<Double>? = null,
    val is_subscriber_router: Boolean? = null,
    val jitter: Double? = null,
    val average_ping_time: Double? = null,
    val connection_quality_color: QualityColorDto? = null,
    val ping_quality: String? = null,
    val packet_loss_quality: String? = null,
    val ping_quality_color: String? = null,
    val packet_loss_quality_color: String? = null,
    val layer_ranking: Long? = null,
)
