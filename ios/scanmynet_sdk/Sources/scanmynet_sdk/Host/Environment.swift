import Foundation

public enum Environment {
    case staging, production, testing

    /// Points the SDK at a self-hosted deployment — an operator running their own
    /// ScanMyNet backend rather than ours.
    ///
    /// `baseUrl` is the **server root** (e.g. `https://smn.example.com/`), not an
    /// endpoint: the SDK still appends its own `/api/v1/…` paths, so the deployment
    /// must expose the same endpoint names ours does.
    ///
    /// `frontendUrl` is the report-viewer root used to assemble the shareable
    /// report link. Pass `nil` when the same host serves the viewer.
    ///
    /// Both are normalised, so a trailing slash is optional.
    case custom(baseUrl: String, frontendUrl: String?)

    /// Convenience for the common case where one host serves both the API and the
    /// report viewer: `.custom("https://smn.example.com/")`.
    public static func custom(_ baseUrl: String) -> Environment {
        .custom(baseUrl: baseUrl, frontendUrl: nil)
    }

    var url: String {
        switch self {
        case .staging:
            return "https://scanmynet-backend.stg.kvm.creativeadvtech.ml/api/v1"
        case .production:
            return "https://scanmynet.earthlink.iq/api/v1"
        case .testing:
            return "https://scanmynet-backend.dev.kvm.creativeadvtech.ml/api/v1"
        case .custom(let baseUrl, _):
            // The built-in cases return an unslashed `…/api/v1` because every call
            // site interpolates "\(env.url)/report/". Match that shape exactly.
            return baseUrl.urlRoot + "/api/v1"
        }
    }

    /// Frontend (report-viewer) base URL. The backend returns the report's
    /// `verification_token` but not a usable viewer link, so the final report URL
    /// is assembled from this base + the token, by the engine.
    var frontendUrl: String {
        switch self {
        case .staging:
            return "https://scanmynet.stg.kvm.creativeadvtech.ml/"
        case .production:
            return "https://scanmynet.earthlink.iq/"
        case .testing:
            return "https://scanmynet-next.dev.prx.creativeadvtech.ml/"
        case .custom(let baseUrl, let frontendUrl):
            // The built-in cases end in "/" because the viewer link interpolates
            // "\(env.frontendUrl)view-report?…".
            return (frontendUrl ?? baseUrl).urlRoot + "/"
        }
    }
}

private extension String {
    /// Normalises a caller-supplied server root. Operators pass these by hand, so
    /// they arrive in whatever shape they were typed (`https://h`, `https://h/`,
    /// with stray whitespace); stripping to a slash-free root lets each call site
    /// append exactly the separator it needs.
    var urlRoot: String {
        var root = trimmingCharacters(in: .whitespacesAndNewlines)
        while root.hasSuffix("/") { root.removeLast() }
        return root
    }
}
