package com.creative.tools.rest.dto

/**
 * Aggregated tests results
 */
data class ReportParamDto(
    val key: String? = null,
    val last_known_public_ip: String? = null,
    val country: String? = null,
    val region: String? = null,
    val isp: String? = "Al-Watani by EarthLink",
    val make: String? = null,
    val model: String? = null,
    val encryption: String? = null,
    val protocols: String? = null,
    val mesh: String? = null,
    val router_ip_address: String? = null,
    val router_mac_address: String? = null,
    val manufacturer: String? = null,
    val hostname: String? = null,
    val model_description: String? = null,
    val model_number: String? = null,
    val friendly_name: String? = null,
    val device_type: String? = null,
    val ssids: List<WifiNetworkDto>? = null,
    val channel_congestion: List<CongestionDto>? = null,
    val firewall: String? = null, //?
    val multicast_disabled: Boolean? = null, //?
    val client_isolation_enabled: Boolean? = null, //?
    val ip_assigned_via_dhcp: Boolean? = null,
    val start: String? = null,
    val duration: Long? = null,
    val platform: String? = null,
    val app: String? = null,
    val route_this_sdk: String? = null,
    val user_public_up_address: String? = null,
    val gps_latitude: Float? = null,
    val gps_longitude: Float? = null,
    val network_speed_down: Float? = null,
    val network_speed_up: Float? = null,
    /** The customer's subscribed speed, when the host app set one; see the builder's `packageSpeedMbps` step. */
    val package_speed_mbps: Double? = null,
    /** The provider's code for the customer's subscription package, when the host app set one; see the builder's `packageKey` step. */
    val package_key: String? = null,
    val network_speed_up_segments: List<Float>? = null,
    val network_speed_down_segments: List<Float>? = null,
    val current_negotiated_link_speed: Float? = null,
    val maximum_link_supported_by_phone: String? = null,
    val network_usage_down: Float? = null,
    val network_usage_up: Float? = null,
    val local_devices: List<LocalDeviceDto>? = null,
    val dns_raw_ping_results: List<DnsPingResultDto>? = null,
    val traceroute: List<TracerouteDto>? = null,
    val server_connectivity: List<ServerConnectivityDto>? = null,
    val port_checks: ArrayList<PortDto>? = null,
    val dns_lookup: List<DnsLookupDto>? = null
)
