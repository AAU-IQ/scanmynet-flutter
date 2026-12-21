package com.creative.tools.rest.dto

/**
 * One DNS lookup of the connectivity test.
 */
data class DnsLookupDto(
    val dns_ip: String? = null,
    val alias: String? = null,
    val reverse_dns: String? = null
)