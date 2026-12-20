import Foundation

/// Minimal type eraser for open JSON values.
///
/// Needed because `device_details.recognition` is a third-party (Fing) payload
/// whose contents are not contractual. Decodes the JSON primitives plus nested
/// arrays and objects; anything else decodes as nil rather than throwing.
public struct AnyCodable: Codable {
    public let value: Any?

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            value = nil
        } else if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let string = try? container.decode(String.self) {
            value = string
        } else if let array = try? container.decode([AnyCodable].self) {
            value = array.map { $0.value }
        } else if let dict = try? container.decode([String: AnyCodable].self) {
            value = dict.mapValues { $0.value }
        } else {
            value = nil
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch value {
        case let bool as Bool: try container.encode(bool)
        case let int as Int: try container.encode(int)
        case let double as Double: try container.encode(double)
        case let string as String: try container.encode(string)
        default: try container.encodeNil()
        }
    }
}

/// A device discovered on the LAN.
///
/// `averagePingTime` is `0` (not nil) when `pingValues` is empty.
/// `connectionQualityColor` is the server's rating: the worse of packet loss and
/// `averagePingTime`. The ping counts only for a real ping series (`numPacketsSent` > 1);
/// a device found only by the TCP sweep carries one connect time and is rated on loss alone.
/// `deviceDetails` is ABSENT — not null — when device recognition did not run.
public struct SMNLocalConnectedDevice: Codable {
    public let deviceName: String?
    public let deviceIP: String?
    public let deviceMacAddress: String?
    public let manufacturer: String?
    public let packetsDropped: Double?
    public let numPacketsSent: Int?
    public let pingValues: [Double]?
    public let isSubscriberPhone: Bool?
    public let averagePingTime: Double?
    public let connectionQualityColor: SMNQualityColor?
    public let isSubscriberRouter: Bool?
    public let deviceDetails: SMNDeviceRecognition?

    enum CodingKeys: String, CodingKey {
        case manufacturer
        case deviceName = "device_name"
        case deviceIP = "device_ip"
        case deviceMacAddress = "device_mac_address"
        case packetsDropped = "packets_dropped"
        case numPacketsSent = "num_packets_sent"
        case pingValues = "ping_values"
        case isSubscriberPhone = "is_subscriber_phone"
        case averagePingTime = "average_ping_time"
        case connectionQualityColor = "connection_quality_color"
        case isSubscriberRouter = "is_subscriber_router"
        case deviceDetails = "device_details"
    }
}

/// A genuine `{quality, color}` struct.
///
/// Not to be confused with `SMNInternetSpeed.connectionQuality`, which is a
/// single-entry map keyed by the label.
public struct SMNQualityColor: Codable {
    public let quality: String?
    public let color: String?
}

/// Third-party (Fing) device recognition. `recognition` is an open payload.
public struct SMNDeviceRecognition: Codable {
    public let mac: String?
    public let recognition: [String: AnyCodable]?
}

/// Router make, model and identity.
///
/// `routerDetails` is present only when `routerMacAddress` is non-nil.
///
/// The fields `age`, `price_at_launch`, `router_firmware` and `type` were
/// REMOVED from the contract — do not add them back.
public struct SMNCustomerRouterDetails: Codable {
    public let make: String?
    public let model: String?
    public let encryption: String?
    public let protocols: String?
    public let mesh: String?
    public let routerIPAddress: String?
    public let routerMacAddress: String?
    public let manufacturer: String?
    public let hostname: String?
    public let modelDescription: String?
    public let modelNumber: String?
    public let friendlyName: String?
    public let deviceType: String?
    public let routerDetails: SMNDeviceRecognition?

    enum CodingKeys: String, CodingKey {
        case make, model, encryption, protocols, mesh, manufacturer, hostname
        case routerIPAddress = "router_ip_address"
        case routerMacAddress = "router_mac_address"
        case modelDescription = "model_description"
        case modelNumber = "model_number"
        case friendlyName = "friendly_name"
        case deviceType = "device_type"
        case routerDetails = "router_details"
    }
}
