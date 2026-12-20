package com.creative.tools.network.scan

import com.creative.tools.rest.dto.ReportParamDto
import com.google.gson.Gson

/**
 * Convenience extension which provides a JSON string representation of [ReportParamDto]
 *
 * @return JSON representation of the receiver
 */
fun ReportParamDto.toJson(): String = Gson().toJson(this)