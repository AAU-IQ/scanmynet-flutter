package com.creative.tools.network.scan

import android.location.Geocoder
import android.net.DhcpInfo
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.util.Log
import com.creative.scanmynet.core.DeviceCredential
import com.creative.scanmynet.core.ScanConfig
import com.creative.scanmynet.core.ScanException
import com.creative.scanmynet.core.ScanListener
import com.creative.scanmynet.core.ScanProgress
import com.creative.scanmynet.core.ScanResult
import com.creative.scanmynet.core.ScanStep
import com.creative.scanmynet.core.Submission
import com.creative.scanmynet.core.createScanner
import com.creative.tools.network.NetworkScanException
import com.creative.tools.network.TAG
import com.creative.tools.network.core.AndroidPlatformHost
import com.creative.tools.network.scan.builder.Builder
import com.creative.tools.network.scan.builder.Context
import com.creative.tools.network.scan.callbacks.DebugCallback
import com.creative.tools.network.scan.callbacks.ErrorCallback
import com.creative.tools.network.scan.callbacks.ProgressCallback
import com.creative.tools.network.scan.callbacks.ResultCallback
import com.creative.tools.network.scan.models.*
import com.creative.tools.rest.RetrofitFactory
import com.creative.tools.rest.dto.ReportParamDto
import com.creative.tools.rest.dto.ReportResponseDto
import com.creative.tools.rest.services.ReportApi
import com.google.android.gms.location.FusedLocationProviderClient
import com.google.gson.Gson
import io.reactivex.rxjava3.android.schedulers.AndroidSchedulers
import io.reactivex.rxjava3.core.Observable
import io.reactivex.rxjava3.core.Single
import io.reactivex.rxjava3.schedulers.Schedulers
import io.reactivex.rxjava3.subjects.PublishSubject
import io.reactivex.rxjava3.subjects.ReplaySubject
import java.net.InetAddress
import java.util.concurrent.LinkedBlockingQueue

/**
 * Performs a series of network tests, submits a report to [baseUrl] defined server and delivers
 * results to [scan] consumer
 *
 * Every test now runs in the shared Rust engine (scanmynet-core), the same code the iOS SDK runs,
 * so both platforms produce one report. This class keeps the public contract: [scan] returns a
 * [Single] that subscribes on [Schedulers.io], and the progress / error / result / debug callbacks
 * fire as before. It is the responsibility of the [scan] observer to observe on the appropriate
 * [Schedulers]
 */

class NetworkScan internal constructor(
    private val wifiManager: WifiManager,
    private val wifiInfo: WifiInfo,
    private val dhcpInfo: DhcpInfo,
    private val gatewayAddress: InetAddress?,
    private val fusedLocationProviderClient: FusedLocationProviderClient,
    private val geocoder: Geocoder,
    private val userKey: String,
    private val appName: String,
    private val apiKey: String,
    private val baseUrl: String,
    private val isOnWifi: () -> Boolean,
    private val packageSpeedMbps: Double? = null,
    private val packageKey: String? = null,
    /** The phone's user-visible name, for its own row in the device list. */
    private val deviceName: String? = null,
    /** ISP-authorized read-only ONT Telnet login; null leaves the fibre reading off. */
    private val ontCredential: DeviceCredential? = null,
    private val ontHost: String? = null,
) {

    /**
     * Provides an instance of the [Builder] object with [Context] as the first step
     */
    companion object {
        fun builder(): Context = Builder()
    }

    internal val progressSubject = ReplaySubject.create<NetworkScanProgress>()
        .apply { observeOn(AndroidSchedulers.mainThread()) }
    internal val errorSubject = PublishSubject.create<NetworkScanError>()
        .apply { observeOn(AndroidSchedulers.mainThread()) }
    internal val resultSubject = ReplaySubject.create<NetworkScanResult>()
        .apply { observeOn(AndroidSchedulers.mainThread()) }
    internal val debugSubject = ReplaySubject.create<ReportParamDto>()
        .apply { observeOn(AndroidSchedulers.mainThread()) }

    private val platform = AndroidPlatformHost(
        wifiManager = wifiManager,
        wifiInfo = wifiInfo,
        dhcpInfo = dhcpInfo,
        gatewayAddress = gatewayAddress,
        fusedLocationProviderClient = fusedLocationProviderClient,
        geocoder = geocoder,
        deviceName = deviceName,
    )

    private val gson = Gson()

    /**
     * Runs the scan in scanmynet-core, which submits the report to [baseUrl] in the form of
     * [ReportParamDto] and hands back the backend's [ReportResponseDto].
     *
     * [scan] also keeps track of tests progress and results via various callbacks.
     * See [DebugCallback], [ErrorCallback], [ProgressCallback] and [ResultCallback]
     *
     * Before any test runs, the device must be on an Al-Watani Wi-Fi network; otherwise the returned
     * [Single] errors with a [ScanPreconditionException] and nothing is measured or submitted.
     * See [checkNetworkPrecondition] for exactly when a scan is refused and when it is let through.
     */
    fun scan(): Single<ReportResponseDto> {
        val reportApi = RetrofitFactory.createReportApiService(baseUrl)
        // Refuse before any test runs when the device is not on an Al-Watani Wi-Fi network; the
        // returned Single errors with a ScanPreconditionException and nothing is measured.
        return checkNetworkPrecondition(
            isOnWifi = isOnWifi,
            askServer = {
                reportApi
                    .getNetworkCheck(apiKey = apiKey)
                    .subscribeOn(Schedulers.io())
                    .map { NetworkVerdict(alWatani = it.data?.is_al_watani) }
            }
        ).flatMap { runCoreScan() }
    }

    private fun runCoreScan(): Single<ReportResponseDto> = Single.create<ReportResponseDto> { emitter ->
        val scanner = createScanner(config(), platform)
        val outcome = LinkedBlockingQueue<Result<ScanResult>>(1)
        scanner.start(object : ScanListener {
            override fun onProgress(progress: ScanProgress) = publishProgress(progress)

            override fun onStepFailed(step: ScanStep, message: String) {
                Log.d(TAG, "error -> [${step.name}] $message")
                val test = step.toSdkStep() ?: return
                errorSubject.onNext(NetworkScanError(test = test, error = NetworkScanException(message)))
            }

            override fun onFinished(result: ScanResult) {
                outcome.offer(Result.success(result))
            }

            override fun onError(error: ScanException) {
                outcome.offer(Result.failure(error))
            }
        })
        // Disposing cancels the scan; the core then reports Cancelled, releasing take() below.
        emitter.setCancellable { scanner.cancel() }

        try {
            val result = outcome.take().getOrThrow()
            runCatching { gson.fromJson(result.reportJson, ReportParamDto::class.java) }
                .getOrNull()?.let(debugSubject::onNext)
            val durationMs = result.durationMs.toLong()
            when (val submission = result.submission) {
                is Submission.Accepted -> {
                    val response = gson.fromJson(submission.body, ReportResponseDto::class.java)
                    resultSubject.onNext(NetworkScanResult(NetworkScanResultStatus.SUCCESS, durationMs))
                    emitter.onSuccess(response)
                }
                is Submission.Rejected -> {
                    resultSubject.onNext(NetworkScanResult(NetworkScanResultStatus.ERROR_SUBMISSION_FAILED, durationMs))
                    emitter.tryOnError(NetworkScanException("report rejected: HTTP ${submission.status} ${submission.body}"))
                }
                is Submission.Failed -> {
                    resultSubject.onNext(NetworkScanResult(NetworkScanResultStatus.ERROR_SUBMISSION_FAILED, durationMs))
                    emitter.tryOnError(NetworkScanException("report submission failed: ${submission.reason}"))
                }
                Submission.Skipped -> emitter.tryOnError(NetworkScanException("report submission skipped"))
            }
        } catch (t: Throwable) {
            // tryOnError: a cancelled (disposed) scan must not route its Cancelled error to
            // RxJavaPlugins and from there to the thread's uncaught handler.
            emitter.tryOnError(t as? NetworkScanException ?: NetworkScanException(t))
        } finally {
            scanner.close()
        }
    }.subscribeOn(Schedulers.io())

    private fun config() = ScanConfig(
        apiKey = apiKey,
        requestKey = userKey,
        appName = appName,
        backendUrl = baseUrl,
        frontendUrl = null,
        platformLabel = "Android ${Build.VERSION.RELEASE}",
        sdkVersion = HOST_VERSION,
        isp = null,
        packageSpeedMbps = packageSpeedMbps?.toFloat(),
        packageKey = packageKey,
        // Without a router table, announcements alone find only self-announcing devices (4 of ~11
        // on a measured home network); the sweep adds the phones and tablets, as this SDK always did.
        allowLanSweep = true,
        gatewayCredential = null,
        ontCredential = ontCredential,
        ontHost = ontHost,
        speedDownloadUrl = null,
        speedUploadUrl = null,
        skipSubmission = false,
        skipSteps = emptyList(),
    )

    private fun publishProgress(progress: ScanProgress) {
        val current = progress.step.toSdkStep() ?: return
        progressSubject.onNext(
            NetworkScanProgress(
                percent = progress.fraction,
                currentStep = current,
                nextStep = progress.nextStep?.toSdkStep() ?: NetworkScanStep.RESULT_SUBMISSION,
                duration = progress.stepDurationMs.toLong(),
                skippedReason = progress.skippedReason,
            )
        )
    }

    /** The core's steps carry the same names as [NetworkScanStep]; one without a twin is not announced. */
    private fun ScanStep.toSdkStep(): NetworkScanStep? =
        NetworkScanStep.entries.firstOrNull { it.name == name }
}

/**
 * What each report sends as `sdk_details.route_this_sdk`: the release of this Android host code.
 * It continues the numbering of the Android SDK this code came from.
 */
internal const val HOST_VERSION = "v1.12.0"
