package com.creative.tools.rest.dto.response

/**
 * What the customer is advised to do after a scan: one of the backend's recommended actions.
 *
 * [ReportDto.recommended_actions] lists them most urgent first (the report page shows the first). Each
 * text comes in every language the backend has, keyed by language code (`en`, `ar`), so an app picks one
 * and needs no copy of its own; fall back to `en` when the language it wants is missing.
 *
 * [key] is a stable identifier (`delay_and_loss`, `weak_wifi_with_loss`, ...): branch on it, never on a
 * text. [priority] is 1 (most urgent) to 3. [technical_state] is a short English description for support
 * staff, not for the customer.
 *
 * The list is empty when the scan found nothing to act on; see [ReportDto.no_instructions] for what to
 * show then.
 */
data class RecommendedActionDto(
    val key: String? = null,
    val priority: Long? = null,
    val technical_state: String? = null,
    val title: Map<String, String>? = null,
    val message: Map<String, String>? = null,
    val recommended_action: Map<String, String>? = null,
)
