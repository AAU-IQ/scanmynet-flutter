package com.creative.tools.rest.dto.response

/**
 * The full report payload returned alongside the hosted report URL.
 *
 * All 15 section keys are always present in the JSON, but every one is
 * modelled nullable: the parent `report` object itself is optional, and an
 * absent parent makes every child absent.
 *
 * Two more keys, [recommended_actions] and [no_instructions], are what the customer's report page shows
 * under the overall status. They are in this response only, not in a stored report, and an older backend
 * does not send them (both read as null).
 *
 * This mirrors the frontend contract and evolves with it — it is NOT a stable
 * versioned schema. Consumers must decode leniently and tolerate new keys.
 */
data class ReportDto(
    val customer_details: CustomerDetailsDto? = null,
    val sdk_details: SdkDetailsDto? = null,
    val router_usage_during_scan: RouterUsageDto? = null,
    val customer_internet_speed: InternetSpeedDto? = null,
    val basic_connectivity: BasicConnectivityDto? = null,
    val local_connected_devices: List<LocalConnectedDeviceDto>? = null,
    val customer_router_details: CustomerRouterDetailsDto? = null,
    val network_topology: NetworkTopologyDto? = null,
    val user_wifi_network: WifiNetworkResultDto? = null,
    val network_congestion: NetworkCongestionDto? = null,
    val connection_quality: List<DnsQualityDto>? = null,
    val traceroute: List<TracerouteResultDto>? = null,
    val alerts: List<AlertDto>? = null,
    val actions: List<ActionDto>? = null,
    val incomplete_analysis: Boolean? = null,
    /** The customer's advice, most urgent first; empty when the scan found nothing to act on. */
    val recommended_actions: List<RecommendedActionDto>? = null,
    /**
     * "No instructions" by language (`en`, `ar`) when the overall status is Good and there is no action to
     * show, else null. Show it in place of the advice. An action is never hidden by a Good status.
     */
    val no_instructions: Map<String, String>? = null,
)
