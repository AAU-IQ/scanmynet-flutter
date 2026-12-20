package com.creative.tools.rest.dto.config

/**
 * Response wrapper for GET /network/check.
 *
 * `data.is_al_watani` is `true` or `false` when the backend can tell, and `null` when it cannot
 * (no ranges configured, or a proxy hid the caller). The scan treats `null` as "go ahead" — see
 * `NetworkPrecondition`.
 */
data class NetworkCheckDto(
    val data: NetworkCheckValueDto? = null
)

data class NetworkCheckValueDto(
    val is_al_watani: Boolean? = null
)
