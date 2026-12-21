package com.creative.tools.network.core

import android.location.Geocoder
import android.net.DhcpInfo
import android.net.TrafficStats
import android.net.wifi.ScanResult
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.util.Log
import com.creative.scanmynet.core.DeviceLocation
import com.creative.scanmynet.core.InterfaceCounters
import com.creative.scanmynet.core.LogLevel
import com.creative.scanmynet.core.NetworkSnapshot
import com.creative.scanmynet.core.PlatformHost
import com.creative.scanmynet.core.WifiScanEntry
import com.creative.tools.network.TAG
import com.creative.tools.network.getIpAddress
import com.creative.tools.network.getLocalIpAddress
import com.creative.tools.network.getLocalMacAddress
import com.creative.tools.network.wifiStandardLabel
import com.google.android.gms.location.FusedLocationProviderClient
import java.net.InetAddress
import java.net.NetworkInterface
import java.util.concurrent.TimeUnit

/**
 * What the shared Rust core (scanmynet-core) needs from Android: the things only the OS can
 * answer. Every measurement (HTTP, ping, traceroute, DNS, ports, SSDP, mDNS, the speed test) runs
 * in the core. The core calls these on its own blocking threads, never the main thread, and every
 * method degrades to null/empty instead of throwing.
 */
internal class AndroidPlatformHost(
    private val wifiManager: WifiManager,
    private val wifiInfo: WifiInfo,
    private val dhcpInfo: DhcpInfo,
    private val gatewayAddress: InetAddress?,
    private val fusedLocationProviderClient: FusedLocationProviderClient,
    private val geocoder: Geocoder,
    private val deviceName: String? = null,
) : PlatformHost {

    private var multicastLock: WifiManager.MulticastLock? = null

    @Suppress("DEPRECATION")
    private val wifiNetworks = FreshWifiScan(
        saved = { wifiManager.scanResults.orEmpty() },
        requestScan = wifiManager::startScan,
    )

    override fun log(level: LogLevel, message: String) = logToLogcat(level, message)

    override fun networkSnapshot(): NetworkSnapshot {
        val local = getLocalIpAddress()
        val prefix = runCatching {
            NetworkInterface.getByInetAddress(local)?.interfaceAddresses
                ?.firstOrNull { it.address == local }?.networkPrefixLength?.toInt()
        }.getOrNull()
        val frequency = wifiInfo.frequency.takeIf { it > 0 }
        return NetworkSnapshot(
            localIpv4 = local.getIpAddress(),
            prefixLength = prefix?.takeIf { it in 0..32 }?.toUByte(),
            gatewayIpv4 = gatewayAddress.getIpAddress(),
            localMac = getLocalMacAddress().takeIf { it.isNotBlank() && it != "unknown" },
            ssid = wifiInfo.ssid?.removeSurrounding("\"")?.takeIf { it.isNotBlank() && it != UNKNOWN_SSID },
            bssid = wifiInfo.bssid?.takeIf { it != INVALID_BSSID },
            rssiDbm = wifiInfo.rssi.takeIf { frequency != null },
            frequencyMhz = frequency?.toUInt(),
            linkSpeedMbps = wifiInfo.linkSpeed.takeIf { it >= 0 }?.toFloat(),
            wifiStandard = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) wifiStandardLabel(wifiInfo.wifiStandard) else null,
            security = securityLabel(),
            ipAssignedViaDhcp = dhcpInfo.ipAddress != 0,
            maxLinkSpeed = null,
            deviceName = deviceName?.takeIf { it.isNotBlank() } ?: Build.MODEL,
        )
    }

    override fun wifiScan(): List<WifiScanEntry> = try {
        if (!wifiManager.isWifiEnabled) emptyList()
        else wifiNetworks.results().map { scan ->
            WifiScanEntry(
                ssid = scan.SSID.orEmpty(),
                bssid = scan.BSSID.orEmpty(),
                capabilities = scan.capabilities.orEmpty(),
                frequencyMhz = scan.frequency.coerceAtLeast(0).toUInt(),
                levelDbm = scan.level,
                channelWidthMhz = scan.widthMhz().toUInt(),
            )
        }
    } catch (e: SecurityException) {
        Log.d(TAG, "Wi-Fi scan results need location permission: ${e.message}")
        emptyList()
    }

    /** The SDK's existing fused-location + geocoder path, blocking on the core's thread. */
    override fun location(): DeviceLocation? = try {
        val location = LocationDiscovery(fusedLocationProviderClient)
            .timeout(15, TimeUnit.SECONDS)
            .blockingGet()
        val info = ReverseGeocode(geocoder, location)
            .timeout(10, TimeUnit.SECONDS)
            .onErrorReturn { LocationInfo(location) }
            .blockingGet()
        DeviceLocation(
            latitude = location.latitude.toDouble(),
            longitude = location.longitude.toDouble(),
            country = info.country,
            region = info.region,
        )
    } catch (t: Throwable) {
        Log.d(TAG, "location unavailable: ${t.message}")
        null
    }

    override fun interfaceCounters(): InterfaceCounters? {
        val rx = TrafficStats.getTotalRxBytes()
        val tx = TrafficStats.getTotalTxBytes()
        if (rx < 0 || tx < 0) return null // TrafficStats.UNSUPPORTED
        return InterfaceCounters(rxBytes = rx.toULong(), txBytes = tx.toULong())
    }

    /** SSDP and mDNS replies are dropped by the Wi-Fi driver unless a multicast lock is held. */
    @Synchronized
    override fun setMulticastEnabled(enabled: Boolean) {
        try {
            if (enabled && multicastLock?.isHeld != true) {
                multicastLock = wifiManager.createMulticastLock("scanmynet-core").apply {
                    setReferenceCounted(false)
                    acquire()
                }
            } else if (!enabled) {
                multicastLock?.takeIf { it.isHeld }?.release()
                multicastLock = null
            }
        } catch (e: RuntimeException) {
            Log.d(TAG, "multicast lock: ${e.message}")
        }
    }

    private fun securityLabel(): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return null
        return when (wifiInfo.currentSecurityType) {
            WifiInfo.SECURITY_TYPE_OPEN -> "OPEN"
            WifiInfo.SECURITY_TYPE_WEP -> "WEP"
            WifiInfo.SECURITY_TYPE_PSK -> "WPA2-PSK"
            WifiInfo.SECURITY_TYPE_EAP -> "WPA-EAP"
            WifiInfo.SECURITY_TYPE_SAE -> "WPA3-SAE"
            WifiInfo.SECURITY_TYPE_OWE -> "OWE"
            WifiInfo.SECURITY_TYPE_WAPI_PSK -> "WAPI-PSK"
            WifiInfo.SECURITY_TYPE_WAPI_CERT -> "WAPI-CERT"
            else -> null
        }
    }

    private fun ScanResult.widthMhz(): Int = when (channelWidth) {
        ScanResult.CHANNEL_WIDTH_160MHZ -> 160
        ScanResult.CHANNEL_WIDTH_80MHZ_PLUS_MHZ,
        ScanResult.CHANNEL_WIDTH_80MHZ -> 80
        ScanResult.CHANNEL_WIDTH_40MHZ -> 40
        ScanResult.CHANNEL_WIDTH_20MHZ -> 20
        else -> 0
    }

    private companion object {
        const val INVALID_BSSID = "02:00:00:00:00:00"
        const val UNKNOWN_SSID = "<unknown ssid>"
    }
}

/**
 * For entry points that need nothing from the OS but a logger (the standalone speed test).
 */
internal object LogOnlyPlatformHost : PlatformHost {
    override fun log(level: LogLevel, message: String) = logToLogcat(level, message)
    override fun networkSnapshot() = NetworkSnapshot(null, null, null, null, null, null, null, null, null, null, null, null, null, null)
    override fun wifiScan(): List<WifiScanEntry> = emptyList()
    override fun location(): DeviceLocation? = null
    override fun interfaceCounters(): InterfaceCounters? = null
    override fun setMulticastEnabled(enabled: Boolean) {}
}

internal fun logToLogcat(level: LogLevel, message: String) {
    when (level) {
        LogLevel.DEBUG -> Log.d(TAG, message)
        LogLevel.INFO -> Log.i(TAG, message)
        LogLevel.WARN -> Log.w(TAG, message)
        LogLevel.ERROR -> Log.e(TAG, message)
    }
}
