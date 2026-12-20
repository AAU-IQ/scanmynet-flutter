import Foundation

public class ScanMyNetConfiguration {
    
    var apiKey: String
    var requestKey: String
    /// The host app's name, reported as the `app` field.
    ///
    /// Android has always sent the embedding app's name here. This side had no
    /// way to say what it was, so every iOS report claimed to come from an app
    /// called "ScanMyNet" whoever had actually embedded the SDK. Left nil, that
    /// remains the behaviour.
    var appName: String?
    var environment: Environment
    /// The customer's subscribed (package) speed in Mbps, when the host app knows it, so the report
    /// can rate the measured download speed against what the customer pays for: Good from 80% of it,
    /// Moderate from 50%. Without one the download speed is rated on fixed bands: Good above 30 Mbps,
    /// Moderate 15 to 30, Poor below 15. See `PackageSpeed.sanitized(_:)` for what is dropped.
    var packageSpeedMbps: Double?
    /// The provider's code for the customer's subscription package, when the host app knows it. The backend
    /// looks the package up and rates the download speed with that package's own limits. Without a key, or
    /// with one the backend does not know, the package speed (if set) and then the fixed bands apply.
    /// See `PackageKey.sanitized(_:)` for what is dropped.
    var packageKey: String?

    /// ISP-authorized, read-only ONT Telnet login. Set it to enable the fibre (ONT) reading;
    /// without it nothing is read, and the credential is used only for the scan — never stored,
    /// logged, or shipped in the SDK.
    var ontUsername: String?
    var ontPassword: String?
    /// The ONT's address when known; otherwise the gateway and the usual 192.168.100.1 are tried.
    var ontHost: String?

    public init(apiKey: String? = nil, requestKey: String? = nil, appName: String? = nil, environment: Environment,
                packageSpeedMbps: Double? = nil, packageKey: String? = nil,
                ontUsername: String? = nil, ontPassword: String? = nil, ontHost: String? = nil) {
        // No hardcoded fallback key: a nil/missing apiKey must fail loud (backend
        // 401) rather than silently authenticate with an embedded credential that
        // would ship inside the compiled framework. Callers must supply their key.
        self.apiKey = apiKey ?? ""
        self.requestKey = requestKey ?? "55a4cfca-f4bb-40d9-924a-83c09d945ac0"
        self.appName = appName
        self.environment = environment
        self.packageSpeedMbps = PackageSpeed.sanitized(packageSpeedMbps)
        self.packageKey = PackageKey.sanitized(packageKey)
        self.ontUsername = ontUsername
        self.ontPassword = ontPassword
        self.ontHost = ontHost
    }
    
}

enum PackageSpeed {
    /// The largest speed, in Mbps, the backend accepts in any speed field. A report carrying a larger one
    /// is refused whole with HTTP 400 (`DiagnosticRanges.max_speed`).
    static let maxMbps = 100_000.0

    /// The package speed as it will be sent, or nil to send none.
    ///
    /// Drops a value that cannot be a speed: zero or negative (an app that does not know the package
    /// speed naturally passes 0), NaN and infinity (`JSONEncoder` throws on them, which would lose the
    /// whole report), and anything the backend would refuse the report for. The scan then goes out
    /// without a package speed and is rated on the absolute bands.
    static func sanitized(_ mbps: Double?) -> Double? {
        guard let mbps = mbps, mbps.isFinite, mbps > 0, mbps <= maxMbps else { return nil }
        return mbps
    }
}

enum PackageKey {
    /// The longest package key the backend stores (`StringParams.short_string_length`); a longer one cannot
    /// match any package.
    static let maxLength = 100

    /// The package key as it will be sent, or nil to send none.
    ///
    /// Trims the key and drops one that cannot identify a package: blank (an app that has no key naturally
    /// passes an empty string) or longer than any stored key. The scan then goes out without a key and is
    /// rated by the package speed or the fixed bands.
    static func sanitized(_ key: String?) -> String? {
        guard let trimmed = key?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty, trimmed.count <= maxLength else { return nil }
        return trimmed
    }
}
