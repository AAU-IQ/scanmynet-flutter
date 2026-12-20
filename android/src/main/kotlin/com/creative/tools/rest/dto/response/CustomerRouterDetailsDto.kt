package com.creative.tools.rest.dto.response

/**
 * Router make, model and identity.
 *
 * [router_details] is present only when [router_mac_address] is non-null.
 *
 * The fields `age`, `price_at_launch`, `router_firmware` and `type` were
 * REMOVED from the contract — do not add them back.
 */
data class CustomerRouterDetailsDto(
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
    val router_details: DeviceRecognitionDto? = null,
)
