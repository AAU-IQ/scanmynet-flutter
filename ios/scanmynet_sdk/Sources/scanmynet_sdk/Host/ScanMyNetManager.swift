import Foundation
import UIKit

public protocol ScanMyNetDelegate {
    func scanStarted()
    func scanFinished(reportUrl: String)
    /// Called with the full report payload alongside the hosted report URL.
    ///
    /// Defaulted so existing conformers that implement only
    /// `scanFinished(reportUrl:)` keep compiling and keep receiving the
    /// completion signal. `report` is nil when the backend omitted the payload
    /// or it failed to decode.
    func scanFinished(reportUrl: String, report: SMNReportPayload?)
    /// Called with the report's server-side identifiers alongside the payload.
    ///
    /// Defaulted the same way, so conformers of either older shape keep
    /// compiling and keep being told the scan finished. `reportId` and
    /// `customerId` are what the submission response returns next to `report`;
    /// they used to be decoded and then dropped here, which is why they arrived
    /// on Android and were always nil on iOS.
    func scanFinished(reportUrl: String, reportId: String?, customerId: String?, report: SMNReportPayload?)
    /// Called once the report has been sent, before `scanFinished` or `scanFailed`, with the exact
    /// JSON the scan sent and the server's answer as it came back (empty when no answer arrived).
    ///
    /// For a test screen that shows the raw data. Defaulted, so an app that does not need it
    /// implements nothing.
    func scanReportSent(sentReport: String, response: String)
    func nextScanStarted(value: String)
    func scanProgress(value: Float)
    func scanServiceFailed(type: String, with error: Error)
    /// A step ran but had nothing to report, and `reason` says why in English. Not a failure:
    /// `scanServiceFailed` is not called for it. Defaulted, so an app may ignore it.
    func scanStepSkipped(type: String, reason: String)
    func scanFailed(with error: Error, response: String)
    func scanCanceled()

    func serviceTriggered(log: String)
    func getRequestData(request: URLRequest?, response: HTTPURLResponse?, error: Error?)
}

public extension ScanMyNetDelegate {
    func scanFinished(reportUrl: String, report: SMNReportPayload?) {
        scanFinished(reportUrl: reportUrl)
    }

    func scanFinished(reportUrl: String, reportId: String?, customerId: String?, report: SMNReportPayload?) {
        scanFinished(reportUrl: reportUrl, report: report)
    }

    func scanReportSent(sentReport: String, response: String) {}

    func scanStepSkipped(type: String, reason: String) {}
}

/// Why a scan was refused before it started.
///
/// Delivered through `ScanMyNetDelegate.scanFailed(with:response:)` before any service runs, so nothing
/// is measured and nothing is submitted. Both cases have the same customer-facing fix (connect to your
/// Al-Watani Wi-Fi), so a host app can show `localizedDescription` as is; the distinction is for logging.
/// The message is English: localise it in your app by switching on the case.
public enum ScanPreconditionError: Error, LocalizedError, Equatable {
    /// The device's current network is not Wi-Fi (typically 4G).
    case notOnWiFi
    /// The device is on Wi-Fi, but the backend says that Wi-Fi is not an Al-Watani network.
    case notAlWatani

    public var errorDescription: String? {
        "You are not connected to Al-Watani network. Please connect to your Al-Watani Wi-Fi network and run the test again."
    }
}


/// Runs a scan and reports it through `ScanMyNetDelegate`.
///
/// Every test runs in scanmynet-core, the shared Rust engine, which is the same code the Android side
/// runs, so both platforms produce one report. This class starts it, answers it through
/// `IOSPlatformHost`, and delivers its events to the delegate on the main queue.
public class ScanMyNetManager {

    public var delegate: ScanMyNetDelegate?

    private let configuration: ScanMyNetConfiguration
    private var scanner: Scanner?
    private var isCancelled = false

    /// Bumped by every `start()`. The network check completes asynchronously, so a callback from an
    /// earlier start (start, cancel, start again within the check's few seconds) must be told apart
    /// from the current one and ignored.
    private var scanGeneration = 0

    public init(configuration: ScanMyNetConfiguration) {
        self.configuration = configuration
        // As the SDK always did on creation: ask for location (iOS hides the SSID/BSSID and GPS
        // without it) and raise the Local Network prompt before the scan needs either.
        PermissionPrimer.shared.prime()
    }

    /// Run `start` to collect user connection speed
    public func start() {
        isCancelled = false
        scanGeneration += 1
        let generation = scanGeneration

        delegate?.scanStarted()

        // Refuse before the scan runs when the device is not on an Al-Watani Wi-Fi network: such a
        // scan only hangs or comes back empty. Fails open whenever the check itself is unsure (see
        // `NetworkPrecondition`), so a legitimate customer is never blocked by it.
        NetworkPrecondition.check(env: configuration.environment, apiKey: configuration.apiKey) { [weak self] result in
            // `cancel()` during the check wins, and so does a newer `start()`.
            guard let self = self, !self.isCancelled, generation == self.scanGeneration else { return }
            switch result {
            case .allowed:
                let scanner = createScanner(config: self.coreConfig(), platform: IOSPlatformHost.shared)
                self.scanner = scanner
                scanner.start(listener: Listener(manager: self))
                self.delegate?.nextScanStarted(value: "Working on \(CoreScanStep.setup.desc) ...")
            case .blocked(let error):
                self.delegate?.scanFailed(with: error, response: error.localizedDescription)
            }
        }
    }

    /// Run `cancel` to terminate the test
    public func cancel() {
        isCancelled = true
        scanner?.cancel()
        scanner = nil
        // Progress first, then the cancel: `scanCanceled` has to be the last thing a host app
        // hears, or Flutter's UI is left on "Scanning...".
        delegate?.scanProgress(value: 0)
        delegate?.scanCanceled()
    }

    private func coreConfig() -> CoreScanConfig {
        let env = configuration.environment
        var root = env.url
        if root.hasSuffix("/api/v1") { root.removeLast("/api/v1".count) }
        return CoreScanConfig(
            apiKey: configuration.apiKey,
            requestKey: configuration.requestKey,
            appName: configuration.appName.nonBlank,
            backendUrl: root,
            frontendUrl: env.frontendUrl,
            platformLabel: "iOS \(UIDevice.current.systemVersion)",
            sdkVersion: hostVersion,
            isp: nil,
            packageSpeedMbps: configuration.packageSpeedMbps.map { Float($0) },
            packageKey: configuration.packageKey,
            // Without a router table, announcements alone find only self-announcing devices (4 of
            // ~11 on a measured home network); the sweep adds the phones and tablets.
            allowLanSweep: true,
            gatewayCredential: nil,
            ontCredential: configuration.ontUsername.map {
                DeviceCredential(username: $0, password: configuration.ontPassword ?? "")
            },
            ontHost: configuration.ontHost.nonBlank,
            speedDownloadUrl: nil,
            speedUploadUrl: nil,
            skipSubmission: false,
            skipSteps: []
        )
    }

    // MARK: - Core callbacks, on the main queue

    fileprivate func progressed(_ progress: CoreScanProgress) {
        guard !isCancelled else { return }
        let log = "\(progress.step.desc)\nTest Done\nduration: \(String(format: "%.2f", Double(progress.stepDurationMs) / 1000))s; progress: \(String(format: "%.2f", progress.fraction * 100))"
        delegate?.serviceTriggered(log: log)
        delegate?.scanProgress(value: progress.fraction * 100)
        if let reason = progress.skippedReason {
            delegate?.scanStepSkipped(type: progress.step.desc, reason: reason)
        }
        if let next = progress.nextStep {
            delegate?.nextScanStarted(value: "Working on \(next.desc) ...")
        }
    }

    fileprivate func stepFailed(_ step: CoreScanStep, message: String) {
        guard !isCancelled else { return }
        let error = NSError(domain: "ScanMyNet", code: 0, userInfo: [NSLocalizedDescriptionKey: message])
        delegate?.scanServiceFailed(type: step.desc, with: error)
    }

    fileprivate func finished(_ result: CoreScanResult) {
        guard !isCancelled else { return }
        scanner = nil
        delegate?.serviceTriggered(log: "Tests finished at \(Date())")
        switch result.submission {
        case let .accepted(status, body, _, viewerUrl, reportId, customerId):
            let payload = try? JSONDecoder().decode(ReportResponse.self, from: Data(body.utf8))
            requestData(status: Int(status), error: nil)
            delegate?.scanReportSent(sentReport: result.reportJson, response: body)
            delegate?.scanFinished(reportUrl: viewerUrl, reportId: reportId, customerId: customerId, report: payload?.report)
        case let .rejected(status, body):
            requestData(status: Int(status), error: nil)
            delegate?.scanReportSent(sentReport: result.reportJson, response: body)
            delegate?.scanFailed(with: ReportSubmissionError.rejected(status: Int(status)), response: body)
        case let .failed(reason):
            let error = NSError(domain: "ScanMyNet", code: 0, userInfo: [NSLocalizedDescriptionKey: reason])
            requestData(status: nil, error: error)
            delegate?.scanReportSent(sentReport: result.reportJson, response: "")
            delegate?.scanFailed(with: error, response: "")
        case .skipped:
            delegate?.scanFailed(with: ReportSubmissionError.empty, response: "")
        }
    }

    fileprivate func failed(_ error: CoreScanError) {
        scanner = nil
        if case .Cancelled = error { return } // cancel() already told the delegate
        guard !isCancelled else { return }
        delegate?.scanFailed(with: error, response: "")
    }

    /// The submission's request and response, as `getRequestData` has always reported them.
    private func requestData(status: Int?, error: Error?) {
        guard let url = URL(string: "\(configuration.environment.url)/report/") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        let response = status.flatMap { HTTPURLResponse(url: url, statusCode: $0, httpVersion: "HTTP/1.1", headerFields: nil) }
        delegate?.getRequestData(request: request, response: response, error: error)
    }

    /// Hops the core's callbacks onto the main queue, where every delegate event has always fired.
    private final class Listener: ScanListener {
        private weak var manager: ScanMyNetManager?

        init(manager: ScanMyNetManager) { self.manager = manager }

        func onProgress(progress: CoreScanProgress) {
            DispatchQueue.main.async { self.manager?.progressed(progress) }
        }

        func onStepFailed(step: CoreScanStep, message: String) {
            DispatchQueue.main.async { self.manager?.stepFailed(step, message: message) }
        }

        func onFinished(result: CoreScanResult) {
            DispatchQueue.main.async { self.manager?.finished(result) }
        }

        func onError(error: CoreScanError) {
            DispatchQueue.main.async { self.manager?.failed(error) }
        }
    }
}

extension CoreScanStep {
    /// The names the delegate's progress strings have always used.
    var desc: String {
        switch self {
        case .setup: return "Setup"
        case .routerUpnp: return "Router UPNP"
        case .speedTest: return "Speed Test"
        case .connectivityTest: return "Connectivity Test"
        case .publicIpFetch: return "Public IP Fetch"
        case .gpsLocationFetch: return "Location"
        case .traceroute: return "Traceroute"
        case .wifiCongestionTest: return "Wi-Fi Congestion"
        case .wifiDiscovery: return "Wi-Fi Discovery"
        case .connectionQualityTest: return "Connection Quality"
        case .lanDiscovery: return "Lan Discovery"
        case .ontReading: return "ONT Reading"
        case .additionalData: return "Additional Data"
        case .resultSubmission: return "Result Submission"
        }
    }
}

/// What each report sends as `sdk_details.route_this_sdk`: the release of this iOS host code. It
/// continues the numbering of the iOS SDK this code came from.
let hostVersion = "v1.0.0"
