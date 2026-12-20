package com.creative.tools.rest.dto

/**
 * One device found on the local network.
 */
data class LocalDeviceDto(
    val device_name: String? = null,
    val device_ip: String? = null,
    val device_mac_address: String? = null,
    val manufacturer: String? = null,
    val packets_dropped: Int = 0,
    val num_packets_sent: Int = 0,
    val ping_values: ArrayList<Float> = arrayListOf(),
    val is_subscriber_phone: Boolean? = null
)