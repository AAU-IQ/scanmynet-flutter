package com.creative.tools.network.scan.builder

/**
 * Selects the backend a [com.creative.tools.network.scan.NetworkScan] reports to.
 *
 * A sealed class rather than an enum because [Custom] carries URLs supplied at
 * runtime, which an enum constant cannot. This mirrors the iOS SDK's
 * `Environment`, whose `.custom(baseUrl:frontendUrl:)` case does the same.
 *
 * Naming note: the development backend is [Dev] here and in the Flutter plugin's
 * `ScanEnvironment`; the iOS SDK spells the same backend `.testing`.
 */
sealed class Environment {

    /**
     * Server root the report is submitted to. Always ends in `/`: the REST
     * endpoints are declared relative to it (`api/v1/report/`), and Retrofit
     * rejects a base URL without a trailing slash.
     */
    abstract val baseUrl: String

    /**
     * Report-viewer root. The backend returns a report's `verification_token`
     * but not a usable viewer link, so callers assemble the shareable URL
     * themselves as `"${frontendUrl}view-report?verification_token=$token"`. The portal
     * routes by path, so there is no `#` in the link.
     *
     * Public because — unlike iOS — this SDK does not build that link for you.
     */
    abstract val frontendUrl: String

    object Staging : Environment() {
        override val baseUrl = "https://scanmynet-backend.stg.kvm.creativeadvtech.ml/"
        override val frontendUrl = "https://scanmynet.stg.kvm.creativeadvtech.ml/"
    }

    object Production : Environment() {
        override val baseUrl = "https://scanmynet.earthlink.iq/"
        override val frontendUrl = "https://scanmynet.earthlink.iq/"
    }

    object Dev : Environment() {
        override val baseUrl = "https://scanmynet-backend.dev.kvm.creativeadvtech.ml/"
        override val frontendUrl = "https://scanmynet-next.dev.prx.creativeadvtech.ml/"
    }

    /**
     * A self-hosted deployment — an operator running their own ScanMyNet backend.
     *
     * @param serverRoot the server root, e.g. `https://smn.example.com/`. NOT an
     *   endpoint: the SDK still appends its own `api/v1/…` paths, so the
     *   deployment must expose the same endpoint names ours does. A trailing
     *   slash is optional — it is normalised either way.
     * @param viewerRoot root of the report viewer. Null or blank serves the
     *   viewer from [serverRoot]; it never falls back to our own host, which
     *   would put the operator's `verification_token` on our domain.
     */
    data class Custom @JvmOverloads constructor(
        val serverRoot: String,
        val viewerRoot: String? = null,
    ) : Environment() {

        init {
            require(serverRoot.isNotBlank()) {
                "Environment.Custom requires a server root, e.g. https://smn.example.com/"
            }
        }

        override val baseUrl: String get() = serverRoot.asUrlRoot()

        override val frontendUrl: String
            get() = (viewerRoot?.takeIf { it.isNotBlank() } ?: serverRoot).asUrlRoot()
    }
}

/**
 * Normalises an operator-supplied root to exactly one trailing slash. These are
 * typed by hand, so they arrive as `https://h`, `https://h/`, or padded with
 * whitespace.
 */
private fun String.asUrlRoot(): String = trim().trimEnd('/') + "/"
