import Foundation

/// Hop list and double-NAT detection.
///
/// `otherRouters` is de-duplicated and ordered by first appearance across
/// traceroute hops.
public struct SMNNetworkTopology: Codable {
    public let routerIPAddress: String?
    public let otherRouters: [String]?
    public let otherRoutersDetails: [SMNOtherRouterDetail]?
    /// ABSENT ENTIRELY when no double NAT is found — not null, and not
    /// `{is_double_nat: false}`. Treat nil as "no double NAT".
    public let doubleNatDetected: SMNDoubleNat?

    enum CodingKeys: String, CodingKey {
        case routerIPAddress = "router_ip_address"
        case otherRouters = "other_routers"
        case otherRoutersDetails = "other_routers_details"
        case doubleNatDetected = "double_nat_detected"
    }
}

/// One enriched hop.
///
/// Backend builds these as `{'ip': ip, **ASNLookup.lookup_owner(ip)}`, so the
/// wire shape is `{ip, asn, owner}` — `asn` is easy to miss and was initially
/// dropped on Android.
///
/// `owner` is `"Private"` for RFC-1918 addresses regardless of database state;
/// for public addresses it stays nil until the GeoLite2-ASN database is
/// provisioned server-side.
public struct SMNOtherRouterDetail: Codable {
    public let ip: String?
    public let asn: Int?
    public let owner: String?
}

public struct SMNDoubleNat: Codable {
    public let isDoubleNat: Bool?
    public let doubleNatHop: [String]?

    enum CodingKeys: String, CodingKey {
        case isDoubleNat = "is_double_nat"
        case doubleNatHop = "double_nat_hop"
    }
}

/// A WiFi network — the subscriber's own (`user_wifi_network`, `{}` when it
/// could not be identified, typically location permission denied) or a
/// surrounding one, which additionally carries `isSubscriberSSID`.
///
/// `frequency` is in GHz (e.g. `2.437`, `5.18`), never MHz: show it as `"\(frequency) GHz"`.
/// `signalStrength` is dBm and therefore negative. `channelWidth` is in MHz.
/// A value that is not known is nil, never 0 and never negative. It is always nil
/// for a scan made on iOS, which cannot read the frequency or the signal strength.
public struct SMNWifiNetworkResult: Codable {
    public let ssid: String?
    public let ssidIP: String?
    public let bssid: String?
    public let encryption: String?
    public let frequency: Double?
    public let wpsAvailability: Bool?
    public let signalStrength: Int?
    public let numWifiChannels: Int?
    public let channelWidth: Int?
    public let currentChannel: Int?
    public let isSubscriberSSID: Bool?

    enum CodingKeys: String, CodingKey {
        case ssid, bssid, encryption, frequency
        case ssidIP = "ssid_ip"
        case wpsAvailability = "wps_availability"
        case signalStrength = "signal_strength"
        case numWifiChannels = "num_wifi_channels"
        case channelWidth = "channel_width"
        case currentChannel = "current_channel"
        case isSubscriberSSID = "is_subscriber_ssid"
    }
}

/// Channel congestion and neighbouring networks. `{}` when no SSIDs submitted.
public struct SMNNetworkCongestion: Codable {
    public let userConnection: SMNUserConnection?
    public let environment: SMNCongestionEnvironment?

    enum CodingKeys: String, CodingKey {
        case userConnection = "user_connection"
        case environment
    }
}

/// The subscriber's own connection.
///
/// `numPhoneWifiChannel` is the COUNT of congestion entries, not a channel
/// number — the actual channel is `phoneWifiChannel`.
///
/// `phoneWifiFrequency` is in GHz (e.g. `2.437`, `5.18`), never MHz; nil when it
/// is not known, which is always the case for a scan made on iOS.
public struct SMNUserConnection: Codable {
    public let phoneWifiFrequency: Double?
    public let numPhoneWifiChannel: Int?
    public let numNetworksOnChannel: Int?
    public let phoneWifiChannel: Int?

    enum CodingKeys: String, CodingKey {
        case phoneWifiFrequency = "phone_wifi_frequency"
        case numPhoneWifiChannel = "num_phone_wifi_channel"
        case numNetworksOnChannel = "num_networks_on_channel"
        case phoneWifiChannel = "phone_wifi_channel"
    }
}

/// `surroundingWifiNetworks` excludes the subscriber's own SSID.
public struct SMNCongestionEnvironment: Codable {
    public let channelCongestion: [SMNChannelCongestion]?
    public let surroundingWifiNetworks: [SMNWifiNetworkResult]?

    enum CodingKeys: String, CodingKey {
        case channelCongestion = "channel_congestion"
        case surroundingWifiNetworks = "surrounding_wifi_networks"
    }
}

/// Congestion on one channel.
///
/// `index` is a STRING, not an int.
public struct SMNChannelCongestion: Codable {
    public let index: String?
    public let numNetworks: Int?

    enum CodingKeys: String, CodingKey {
        case index
        case numNetworks = "num_networks"
    }
}
