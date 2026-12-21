package com.creative.tools.rest.dto

import com.creative.tools.rest.dto.response.ReportDto

/**
 * Response of successful [ReportParamDto] submission.
 *
 * `data` is the shipped contract and is unchanged. The remaining fields were
 * added alongside it and are absent on older backends, so all are nullable.
 */
data class ReportResponseDto(
    /**
     * URL leading to the generated report online
     */
    val data: String,
    val report_id: String? = null,
    val customer_id: String? = null,
    val report: ReportDto? = null,
)
