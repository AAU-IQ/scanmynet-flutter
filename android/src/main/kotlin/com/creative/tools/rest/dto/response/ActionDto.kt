package com.creative.tools.rest.dto.response

/**
 * A report recommendation.
 *
 * NOTE the field names differ from [AlertDto]: actions use `action_*`, alerts
 * use `alert_*`. They are not `type` / `message`, and the two are not
 * interchangeable.
 *
 * [action_type] is deliberately a String, not an enum — members are added
 * without an API version bump. Branch on [action_type]; never match on
 * [action_value], which is a display string, sometimes templated at runtime.
 */
data class ActionDto(
    val action_type: String? = null,
    val action_value: String? = null,
)
