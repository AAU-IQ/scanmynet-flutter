import Foundation

/// Subscriber key, public IP and resolved geo.
///
/// `lastKnownPublicIPDetails` keys are CAPITALISED (`Country`, `Region`, `ISP`)
/// and do not follow the snake_case of the rest of the payload. It is held as a
/// raw dictionary so no key transformation is applied — this is also why the
/// decoder must never use `.convertFromSnakeCase`. The dictionary is `{}` when
/// geo did not resolve, and individual keys may be missing rather than null.
public struct SMNCustomerDetails: Codable {
    public let key: String?
    public let lastKnownPublicIP: String?
    public let lastKnownPublicIPDetails: [String: String]?

    enum CodingKeys: String, CodingKey {
        case key
        case lastKnownPublicIP = "last_known_public_ip"
        case lastKnownPublicIPDetails = "last_known_public_ip_details"
    }
}

/// Scan run metadata. `duration` is in seconds.
///
/// When either GPS field is nil the backend emits a `missing_location` alert.
public struct SMNSDKDetails: Codable {
    public let start: String?
    public let duration: Int?
    public let platform: String?
    public let app: String?
    public let routeThisSDK: String?
    public let userPublicUpAddress: String?
    public let gpsLatitude: Double?
    public let gpsLongitude: Double?

    enum CodingKeys: String, CodingKey {
        case start, duration, platform, app
        case routeThisSDK = "route_this_sdk"
        case userPublicUpAddress = "user_public_up_address"
        case gpsLatitude = "gps_latitude"
        case gpsLongitude = "gps_longitude"
    }
}

/// Router usage counters observed during the scan, in Mbps.
public struct SMNRouterUsage: Codable {
    public let networkUsageDown: Double?
    public let networkUsageUp: Double?

    enum CodingKeys: String, CodingKey {
        case networkUsageDown = "network_usage_down"
        case networkUsageUp = "network_usage_up"
    }
}

/// Speed test results.
///
/// `connectionQuality` is a SINGLE-ENTRY MAP keyed by the quality label —
/// `["poor": "red"]`, `["moderate": "yellow"]` or `["good": "green"]` — and is
/// `[:]` when `networkSpeedDown` is nil. It is NOT a `{quality, color}` struct;
/// that shape is `SMNQualityColor`, used elsewhere in the payload.
///
/// The backend rates the download speed, not the SDK: Good above 30 Mbps, Moderate 15 to 30,
/// Poor below 15 -- or, when the app set a package speed, by the share of it delivered (Good from 80%,
/// Moderate from 50%). A report stored earlier keeps the label it was given.
public struct SMNInternetSpeed: Codable {
    public let networkSpeedDown: Double?
    public let networkSpeedUp: Double?
    public let currentNegotiatedLinkSpeed: Double?
    public let maximumLinkSupportedByPhone: String?
    public let networkSpeedUpSegments: [Double]?
    public let networkSpeedDownSegments: [Double]?
    public let connectionQuality: [String: String]?

    enum CodingKeys: String, CodingKey {
        case networkSpeedDown = "network_speed_down"
        case networkSpeedUp = "network_speed_up"
        case currentNegotiatedLinkSpeed = "current_negotiated_link_speed"
        case maximumLinkSupportedByPhone = "maximum_link_supported_by_phone"
        case networkSpeedUpSegments = "network_speed_up_segments"
        case networkSpeedDownSegments = "network_speed_down_segments"
        case connectionQuality = "connection_quality"
    }

    /// Normalises the single-entry map into a usable pair.
    public var quality: (label: String, color: String)? {
        guard let first = connectionQuality?.first else { return nil }
        return (first.key, first.value)
    }
}
