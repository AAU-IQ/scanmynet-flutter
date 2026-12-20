package com.creative.tools.rest.services

import com.creative.tools.rest.dto.ReportParamDto
import com.creative.tools.rest.dto.ReportResponseDto
import com.creative.tools.rest.dto.config.DnsConfigDto
import com.creative.tools.rest.dto.config.NetworkCheckDto
import io.reactivex.rxjava3.core.Single
import retrofit2.http.Body
import retrofit2.http.GET
import retrofit2.http.Header
import retrofit2.http.POST

internal interface ReportApi {

    @POST("api/v1/report/")
    fun postReport(@Header("api-key") apiKey: String, @Body params: ReportParamDto): Single<ReportResponseDto>

    @GET("api/v1/scan_configs/dns_config")
    fun getScanConfigDns(@Header("api-key") apiKey: String): Single<DnsConfigDto>

    @GET("api/v1/network/check")
    fun getNetworkCheck(@Header("api-key") apiKey: String): Single<NetworkCheckDto>
}