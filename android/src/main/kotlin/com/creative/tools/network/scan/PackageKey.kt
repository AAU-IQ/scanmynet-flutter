package com.creative.tools.network.scan

/** The longest package key the backend stores (`StringParams.short_string_length`); a longer one cannot match any package. */
private const val MAX_PACKAGE_KEY_LENGTH = 100

/**
 * The package key as it will be sent, or `null` to send none.
 *
 * Trims the key and drops one that cannot identify a package: blank (an app that has no key naturally
 * passes an empty string) or longer than any stored key. The scan then goes out without a key and is
 * rated by the package speed or the fixed bands, which is always better than losing it.
 */
internal fun sanitizePackageKey(key: String?): String? =
    key?.trim()?.takeIf { it.isNotEmpty() && it.length <= MAX_PACKAGE_KEY_LENGTH }
