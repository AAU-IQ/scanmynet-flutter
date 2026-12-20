package com.creative.tools.network.scan.builder

import android.location.Geocoder
import com.creative.tools.network.*
import com.creative.tools.network.scan.NetworkScan
import com.creative.tools.network.scan.callbacks.DebugCallback
import com.creative.tools.network.scan.callbacks.ErrorCallback
import com.creative.tools.network.scan.callbacks.ProgressCallback
import com.creative.tools.network.scan.callbacks.ResultCallback
import com.creative.tools.network.scan.sanitizePackageKey
import com.creative.tools.network.scan.sanitizePackageSpeed
import java.util.Locale

/**
 * Interface definition for a [Builder] step
 */
interface Context {
    /**
     * Sets [context] for [NetworkScan] construction
     *
     * @param context mandatory param used to access Android framework network services
     */
    fun context(context: android.content.Context): UserKey
}

/**
 * Interface definition for a [Builder] step
 */
interface UserKey {
    /**
     * Sets [userKey] for [NetworkScan] construction
     *
     * @param userKey mandatory param for authenticating the user
     */
    fun userKey(userKey: String): ApiKey
}

/**
 * Interface definition for a [Builder] step
 */
interface ApiKey {
    /**
     * Sets [apiKey] for [NetworkScan] construction
     *
     * @param apiKey mandatory param for authorizing the user
     */
    fun apiKey(apiKey: String): AppName
}

/**
 * Interface definition for a [Builder] step
 */
interface AppName {
    /**
     * Sets [appName] for [NetworkScan] construction
     *
     * @param appName mandatory param. Name of the application that is using the SDK
     */
    fun appName(appName: String): Backend
}

/**
 * Interface definition for a [Builder] step which selects the backend reports
 * are submitted to.
 */
interface Backend {
    /**
     * Sets the [environment] for [NetworkScan] construction
     *
     * @param environment mandatory param. One of [Environment.Staging],
     *   [Environment.Production], [Environment.Dev], or [Environment.Custom]
     *   for a self-hosted deployment
     */
    fun environment(environment: Environment): Build

    /**
     * Sets [baseUrl] for [NetworkScan] construction
     *
     * @param baseUrl mandatory param. Base URL of the service to which reports will be submitted
     */
    @Deprecated(
        message = "Use environment(...) instead; it also carries the report-viewer URL.",
        replaceWith = ReplaceWith("environment(Environment.Custom(baseUrl))"),
    )
    fun baseUrl(baseUrl: String): Build
}

@Deprecated(
    message = "Renamed to Backend, which now offers environment(...) as well as baseUrl(...).",
    replaceWith = ReplaceWith("Backend"),
)
typealias BaseUrl = Backend

/**
 * Interface definition for a [Builder] step used for setting optional callbacks and providing
 * a [build] method for constructing a [NetworkScan] instance
 */
interface Build {
    /**
     * Sets a callback which provides the submitted report at the end of a [NetworkScan] test
     *
     * @param resultCallback sets an optional result callback
     */
    fun resultCallback(resultCallback: ResultCallback): Build

    /**
     * Sets a callback which provides any error that happened during the scan report at the end of
     * a [NetworkScan] test
     *
     * @param errorCallback sets an optional error callback
     */
    fun errorCallback(errorCallback: ErrorCallback): Build

    /**
     * Sets a callback which provides the submitted report at the end of a [NetworkScan] test
     *
     * @param debugCallback sets an optional debug callback
     */
    fun debugCallback(debugCallback: DebugCallback): Build

    /**
     * Sets a callback to track progress of [NetworkScan] scan and perform side effects
     *
     * @param progressCallback sets an optional progress callback
     */
    fun progressCallback(progressCallback: ProgressCallback): Build

    /**
     * Sets the customer's subscribed (package) speed, in Mbps, so the report can rate the measured
     * download speed against what the customer pays for: Good from 80% of it, Moderate from 50%.
     *
     * Optional. Without it, or with a value that cannot be a speed (null, zero, negative, NaN, infinite,
     * above 100,000), the download speed is rated on fixed bands: Good above 30 Mbps, Moderate 15 to 30,
     * Poor below 15. A value that cannot be a speed is dropped rather than sent, because the backend
     * refuses a report carrying one.
     *
     * @param packageSpeedMbps the customer's package speed in decimal Mbps, if the app knows it
     */
    fun packageSpeedMbps(packageSpeedMbps: Double?): Build

    /**
     * Sets the provider's code for the customer's subscription package. The backend looks the package up
     * and rates the download speed with that package's own limits (Poor, Moderate, Good). Without a key, or
     * with one the backend does not know, the package speed (if set) and then the fixed bands apply.
     *
     * The key is trimmed. A blank key, or one longer than the backend stores, is dropped rather than sent.
     *
     * @param packageKey the package key, if the app knows it
     */
    fun packageKey(packageKey: String?): Build

    /**
     * Enables reading the customer's ONT (fibre) diagnostics. Optional.
     *
     * Requires an ISP-authorized, read-only ONT Telnet login: nothing is read without one, and
     * the credential is used only for this scan — never stored, logged, or shipped in the SDK.
     * [host] is the ONT's address when known; otherwise the gateway and the usual 192.168.100.1
     * are tried.
     */
    fun ontCredential(username: String, password: String, host: String? = null): Build

    /**
     * Constructs a [NetworkScan] instance
     */
    fun build(): NetworkScan
}

/**
 * Builder class for [NetworkScan]. This is a step builder which ensures all mandatory fields for
 * [NetworkScan] will be set. It can be accessed via [NetworkScan.builder] method.
 */
class Builder internal constructor() : UserKey, ApiKey, AppName, Context, Backend, Build {
    private lateinit var apiKey: String
    private lateinit var appName: String
    private lateinit var userKey: String
    private lateinit var environment: Environment
    private lateinit var context: android.content.Context
    private var progressCallback: ProgressCallback? = null
    private var resultCallback: ResultCallback? = null
    private var debugCallback: DebugCallback? = null
    private var errorCallback: ErrorCallback? = null
    private var packageSpeedMbps: Double? = null
    private var packageKey: String? = null
    private var ontUsername: String? = null
    private var ontPassword: String? = null
    private var ontHost: String? = null

    override fun apiKey(apiKey: String): AppName =
        apply { this.apiKey = apiKey }

    override fun appName(appName: String): Backend =
        apply { this.appName = appName }

    override fun userKey(userKey: String): ApiKey =
        apply { this.userKey = userKey }

    override fun context(context: android.content.Context): UserKey =
        apply { this.context = context }

    override fun environment(environment: Environment): Build =
        apply { this.environment = environment }

    // Routed through Environment.Custom so a raw URL gets the same normalisation
    // (and non-blank check) as every other path — previously an operator passing
    // "https://host" without the trailing slash crashed inside Retrofit.
    @Deprecated(
        message = "Use environment(...) instead; it also carries the report-viewer URL.",
        replaceWith = ReplaceWith("environment(Environment.Custom(baseUrl))"),
    )
    override fun baseUrl(baseUrl: String): Build =
        environment(Environment.Custom(baseUrl))

    override fun resultCallback(resultCallback: ResultCallback): Build =
        apply { this.resultCallback = resultCallback }

    override fun errorCallback(errorCallback: ErrorCallback): Build =
        apply { this.errorCallback = errorCallback }

    override fun debugCallback(debugCallback: DebugCallback): Build =
        apply { this.debugCallback = debugCallback }

    override fun progressCallback(progressCallback: ProgressCallback): Build =
        apply { this.progressCallback = progressCallback }

    override fun packageSpeedMbps(packageSpeedMbps: Double?): Build =
        apply { this.packageSpeedMbps = sanitizePackageSpeed(packageSpeedMbps) }

    override fun packageKey(packageKey: String?): Build =
        apply { this.packageKey = sanitizePackageKey(packageKey) }

    override fun ontCredential(username: String, password: String, host: String?): Build =
        apply { ontUsername = username; ontPassword = password; ontHost = host }

    override fun build(): NetworkScan {
        // Every scan is created here, so this is the one place guaranteed to run
        // before any of them can produce a late error.
        RxUndeliverableErrors.installIfAbsent()
        return NetworkScan(
            wifiManager = context.getWifiManager(),
            wifiInfo = context.getWifiInfo(),
            dhcpInfo = context.getDhcpInfo(),
            gatewayAddress = if (android.os.Build.VERSION.SDK_INT >= 23) context.getGatewayIPv4() else null,
            fusedLocationProviderClient = context.getFusedLocationProvider(),
            geocoder = Geocoder(context, Locale.ENGLISH),
            userKey = userKey,
            appName = appName,
            apiKey = apiKey,
            baseUrl = environment.baseUrl,
            // Read when the scan starts, not now: the customer may switch networks
            // between building the scan and pressing start.
            isOnWifi = { context.isOnWifi() },
            packageSpeedMbps = packageSpeedMbps,
            packageKey = packageKey,
            deviceName = runCatching {
                android.provider.Settings.Global.getString(context.contentResolver, android.provider.Settings.Global.DEVICE_NAME)
            }.getOrNull(),
            ontCredential = ontUsername?.let { user ->
                com.creative.scanmynet.core.DeviceCredential(user, ontPassword.orEmpty())
            },
            ontHost = ontHost,
        ).apply {
            progressCallback?.let { callback -> progressSubject.subscribe { callback.onProgress(it) } }
            resultCallback?.let { callback -> resultSubject.subscribe { callback.onResult(it) } }
            debugCallback?.let { callback -> debugSubject.subscribe { callback.onResult(it) } }
            errorCallback?.let { callback -> errorSubject.subscribe { callback.onError(it) } }
        }
    }
}