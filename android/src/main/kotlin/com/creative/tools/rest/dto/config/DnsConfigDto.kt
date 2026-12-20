package com.creative.tools.rest.dto.config

/**
 * Response wrapper for GET /scan_configs/dns_config.
 *
 * The backend returns `data` as a JSON array when at least one row exists, and as `{}` (an empty
 * object) when there are none — see CustomResponse.clean() in scanmynet-backend. We model the
 * happy path (list of entries); the empty-object case throws a JsonSyntaxException which the
 * caller catches via `onErrorReturn { emptyList() }` and falls back to `connectionQualityHosts`.
 */
data class DnsConfigDto(
    val data: List<DnsConfigValueDto>? = null
)

data class DnsConfigValueDto(
    val dns_name: String? = null,
    val dns_ip: String? = null,
    val layer: String? = null
)