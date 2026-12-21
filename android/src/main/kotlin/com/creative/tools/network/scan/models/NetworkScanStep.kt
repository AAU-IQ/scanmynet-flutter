package com.creative.tools.network.scan.models

import com.creative.tools.network.scan.NetworkScan
import com.creative.tools.rest.dto.ReportParamDto

/**
 * The steps of [NetworkScan.scan], as [NetworkScanProgress.currentStep] reports them. The
 * measurements themselves run in the shared engine (scanmynet-core).
 */
enum class NetworkScanStep {
    /**
     * Preparation for test execution in [NetworkScan.scan].
     *
     * Executes before all other steps.
     */
    SETUP,

    /**
     * Discover local router UPNP information.
     */
    ROUTER_UPNP,

    /**
     * Port scan, DNS forward and reverse lookup and service availability check on predefined
     * port/services list.
     */
    CONNECTIVITY_TEST,

    /**
     * Upload and download speed test.
     */
    SPEED_TEST,

    /**
     * Public IP discovery.
     */
    PUBLIC_IP_FETCH,

    /**
     * Discover the device's current GPS location.
     */
    GPS_LOCATION_FETCH,

    /**
     * Traceroute to predefined hosts.
     */
    TRACEROUTE,

    /**
     * Tests WiFi networks in range for congestion.
     */
    WIFI_CONGESTION_TEST,

    /**
     * Discovers WiFi networks in range.
     */
    WIFI_DISCOVERY,

    /**
     * Ping multiple predefined hosts and collect ping statistics.
     */
    CONNECTION_QUALITY_TEST,

    /**
     * Discovers LAN devices and associated UPNP info where available.
     */
    LAN_DISCOVERY,

    /**
     * Reads the customer's ONT (fibre) diagnostics. Only runs when an ONT credential was supplied
     * to the builder; otherwise this step never fires.
     */
    ONT_READING,

    /**
     * Collects and calculates additional data for report submission.
     */
    ADDITIONAL_DATA,

    /**
     * Submits the [ReportParamDto]. This is a final step of [NetworkScan.scan]
     */
    RESULT_SUBMISSION
}