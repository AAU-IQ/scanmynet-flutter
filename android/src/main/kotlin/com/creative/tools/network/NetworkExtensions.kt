package com.creative.tools.network

import android.content.Context
import android.net.ConnectivityManager
import android.net.DhcpInfo
import android.net.Network
import android.net.NetworkCapabilities
import android.net.RouteInfo
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import androidx.annotation.RequiresApi
import com.google.android.gms.location.FusedLocationProviderClient
import com.google.android.gms.location.LocationServices
import java.net.*
import java.util.*

internal const val TAG = "ScanMyNet--> "

internal fun InetAddress?.getIpAddress() = this?.hostAddress.sanitizeIp()

internal fun String?.sanitizeIp(): String? =
    this?.replace("/", "")

/**
 * Maps an [android.net.wifi.WifiInfo.getWifiStandard] constant to a human-readable 802.11
 * protocol label. Returns null for unknown/unsupported so the field is simply omitted.
 * Constants are inlined (not referenced) to keep this unit-testable off-device.
 */
internal fun wifiStandardLabel(standard: Int): String? = when (standard) {
    1 -> "802.11a/b/g"          // WIFI_STANDARD_LEGACY
    4 -> "802.11n (Wi-Fi 4)"    // WIFI_STANDARD_11N
    5 -> "802.11ac (Wi-Fi 5)"   // WIFI_STANDARD_11AC
    6 -> "802.11ax (Wi-Fi 6)"   // WIFI_STANDARD_11AX
    7 -> "802.11ad"             // WIFI_STANDARD_11AD
    8 -> "802.11be (Wi-Fi 7)"   // WIFI_STANDARD_11BE
    else -> null                // WIFI_STANDARD_UNKNOWN (0) or unrecognised
}

//@Suppress("DEPRECATION")
//internal fun Context.getWifiInfo(): WifiInfo =
//    (applicationContext.getSystemService(AppCompatActivity.WIFI_SERVICE) as WifiManager)
//        .connectionInfo

@Suppress("DEPRECATION")
internal fun Context.getWifiInfo(): WifiInfo =
    (applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager).connectionInfo

//@Suppress("DEPRECATION")
//internal fun Context.getDhcpInfo(): DhcpInfo =
//    (applicationContext.getSystemService(AppCompatActivity.WIFI_SERVICE) as WifiManager)
//        .dhcpInfo

@Suppress("DEPRECATION")
internal fun Context.getDhcpInfo(): DhcpInfo =
    (applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager).dhcpInfo

//internal fun Context.getWifiManager(): WifiManager =
//    applicationContext
//        .getSystemService(AppCompatActivity.WIFI_SERVICE) as WifiManager

internal fun Context.getWifiManager(): WifiManager =
    applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager

/**
 * Whether the device's active (default) network is Wi-Fi. False on cellular, on a device with no
 * connection, and when the system service is unavailable.
 */
internal fun Context.isOnWifi(): Boolean {
    val connectivityManager = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        ?: return false
    val capabilities = connectivityManager.getNetworkCapabilities(connectivityManager.activeNetwork)
        ?: return false
    return capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)
}

internal fun Context.getFusedLocationProvider(): FusedLocationProviderClient =
    LocationServices.getFusedLocationProviderClient(this)

//@RequiresApi(api = 23)
//internal fun Context.getGatewayIPv4(): InetAddress? {
////    val connectivityManager: ConnectivityManager =
////        getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
//
//    val connectivityManager =
//        context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
//
//    val activeNetwork: Network = connectivityManager.getActiveNetworkCompat() ?: return null
//    val routes: List<RouteInfo> =
//        connectivityManager.getLinkProperties(activeNetwork)?.routes ?: return null
//    for (route in routes) {
//        if (route.isDefaultRoute && route.gateway !is Inet6Address) {
//            return route.gateway
//        }
//    }
//    return null
//}

internal fun Context.getGatewayIPv4(): InetAddress? {
    val connectivityManager =
        getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager

    val activeNetwork: Network = connectivityManager.activeNetwork ?: return null
    val routes: List<RouteInfo> =
        connectivityManager.getLinkProperties(activeNetwork)?.routes ?: return null

    for (route in routes) {
        if (route.isDefaultRoute && route.gateway !is Inet6Address) {
            return route.gateway
        }
    }

    return null
}

internal fun getLocalMacAddress(): String =
    Collections.list(NetworkInterface.getNetworkInterfaces())
        .find { it.name.lowercase() != "wlan0" }?.let { nif ->
            val macBytes: ByteArray = nif.hardwareAddress ?: return ""
            val res1 = StringBuilder()
            for (b in macBytes) {
                res1.append(String.format("%02X:", b))
            }
            if (res1.isNotEmpty()) {
                res1.deleteCharAt(res1.length - 1)
            }
            return res1.toString()
        } ?: "unknown"

internal fun getLocalIpAddress(): InetAddress? {
    try {
        val nics = NetworkInterface.getNetworkInterfaces()
        while (nics.hasMoreElements()) {
            val nic = nics.nextElement()
            val enumeratedIp = nic.inetAddresses
            while (enumeratedIp.hasMoreElements()) {
                val inetAddress = enumeratedIp.nextElement()
                if (!inetAddress.isLoopbackAddress && inetAddress is Inet4Address) {
                    return inetAddress
                }
            }
        }
    } catch (ex: SocketException) {
        ex.printStackTrace()
    }
    return null
}