package com.creative.tools.rest.dto.response

/**
 * Firewall, port, DNS and multicast checks.
 *
 * [servers], [udp] and [tcp] list the *blocked* server names and port numbers.
 *
 * [alerts] is ALWAYS an empty array — real alerts are promoted to the
 * top-level `report.alerts`. It is modelled only so the field is accounted
 * for; do not read it.
 */
data class BasicConnectivityDto(
    val ip_assigned_via_dhcp: Boolean? = null,
    val server_connectivity: List<ServerConnectivityResultDto>? = null,
    val port_checks: List<PortCheckDto>? = null,
    val dns_lookup: List<DnsLookupResultDto>? = null,
    val summary: ConnectivitySummaryDto? = null,
    val servers: List<String>? = null,
    val udp: List<Long>? = null,
    val tcp: List<Long>? = null,
    val firewall: ToggleStateDto? = null,
    val client_isolation: ToggleStateDto? = null,
    val multicast: ToggleStateDto? = null,
    val alerts: List<AlertDto>? = null,
)

/** One reachability probe result. */
data class ServerConnectivityResultDto(
    val name: String? = null,
    val server_status: Boolean? = null,
)

/** One port probe result. */
data class PortCheckDto(
    val port: Long? = null,
    val port_type: String? = null,
    val description: String? = null,
    val port_status: Boolean? = null,
)

/** One DNS resolution result. */
data class DnsLookupResultDto(
    val dns_ip: String? = null,
    val alias: String? = null,
    val reverse_dns: String? = null,
)

/**
 * Roll-up of the three checks above.
 *
 * The three entries do NOT share a type: [server_connectivity] and
 * [port_checks] are `{status, color}` objects, while [dns_lookup] is a plain
 * array of alias strings.
 */
data class ConnectivitySummaryDto(
    val server_connectivity: StatusColorDto? = null,
    val port_checks: StatusColorDto? = null,
    val dns_lookup: List<String>? = null,
)

/** A `{status, color}` roll-up pair. */
data class StatusColorDto(
    val status: String? = null,
    val color: String? = null,
)

/**
 * Firewall / client-isolation / multicast state.
 *
 * [value] is the STRING `"Enabled"` or `"Disabled"`, never a boolean. The
 * whole object is `{}` when the state could not be determined.
 *
 * [alerts] is an ALERT OBJECT or `{}` — not an array. `client_isolation` and
 * `multicast` carry the key only when an alert applies. For `firewall`
 * specifically, [alerts] is seeded with `udp`/`tcp`/`servers` keys holding the
 * blocked lists; the "green" (Disabled) branches reset it to `{}`, but the
 * yellow/red (Enabled) branches merge `alert_type`/`alert_value` on top,
 * leaving all five keys present. The `udp`/`tcp`/`servers` values there
 * duplicate `basic_connectivity.udp`/`tcp`/`servers` at the section level and
 * are not modelled here — [AlertDto] ignores them via Gson and they are safe
 * to ignore.
 */
data class ToggleStateDto(
    val value: String? = null,
    val color: String? = null,
    val status: String? = null,
    val alerts: AlertDto? = null,
)

/**
 * A report alert.
 *
 * [alert_type] is deliberately a String, not an enum — the backend adds
 * members without an API version bump. Branch on [alert_type]; never match on
 * [alert_value], which is a display-ready English string, sometimes templated
 * at runtime.
 *
 * When decoded from `firewall.alerts` (see [ToggleStateDto.alerts]), the
 * source JSON object also carries `udp`/`tcp`/`servers` keys for the blocked
 * lists. Those keys are not modelled here — Gson ignores unknown keys — and
 * they duplicate `basic_connectivity.udp`/`tcp`/`servers`, so nothing is lost.
 */
data class AlertDto(
    val alert_type: String? = null,
    val alert_value: String? = null,
)
