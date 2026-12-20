package com.creative.tools.rest.dto.response

/**
 * Hop list and double-NAT detection.
 *
 * [other_routers] is de-duplicated and ordered by first appearance across
 * traceroute hops.
 */
data class NetworkTopologyDto(
    val router_ip_address: String? = null,
    val other_routers: List<String>? = null,
    val other_routers_details: List<OtherRouterDetailDto>? = null,
    /**
     * ABSENT ENTIRELY when no double NAT is found — not null, and not
     * `{is_double_nat: false}`. Treat null as "no double NAT".
     */
    val double_nat_detected: DoubleNatDto? = null,
)

/**
 * [owner] is `"Private"` for RFC-1918 addresses (unconditionally, regardless of
 * ASN database provisioning); for public addresses it is null until the
 * GeoLite2-ASN database is provisioned server-side.
 */
data class OtherRouterDetailDto(
    val ip: String? = null,
    val asn: Long? = null,
    val owner: String? = null,
)

data class DoubleNatDto(
    val is_double_nat: Boolean? = null,
    val double_nat_hop: List<String>? = null,
)
