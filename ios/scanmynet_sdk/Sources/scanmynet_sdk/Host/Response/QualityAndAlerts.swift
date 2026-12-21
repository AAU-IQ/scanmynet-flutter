import Foundation

/// Per-DNS ping result.
///
/// `layerRanking` is the layer the portal's DNS config gives the server: `0` for the router (when a
/// router config exists), `1` or `2` as the admin set it, and `2` for a server with no config; a
/// config saved without a layer, or before layers were limited to 0-2, can give `3`. The agent
/// portal's diagram groups servers by it, and the backend leaves layer 1 out of its "poor connection
/// outside the home" action. It is not a local / external flag. The entry with `isSubscriberRouter`
/// true is the subscriber's own router, useful for separating in-home from outside-home quality.
///
/// The status the customer sees, for a screen of your own: `pingQuality` and `packetLossQuality` are
/// `excellent`, `good`, `moderate` or `poor`, or nil when the backend cannot judge (a router that answered
/// nothing has no ping rating). `pingQualityColor` and `packetLossQualityColor` are the colour of each
/// (`green` for excellent and good, `yellow` for moderate, `red` for poor, nil with no rating).
///
/// The ping is rated by the limits the provider sets in its dashboard for that server (the router uses the
/// `router` limits), so the same ping can be Good for one provider and Moderate for another; a server with no
/// limits is rated on fixed bands. Packet loss always uses the fixed bands. Show the rating and its colour as
/// given; do not recompute them from `averagePingTime`.
///
/// `connectionQualityColor` is the provider's own threshold colour and is unchanged: it can differ from
/// `pingQualityColor` when the provider ranks the server by packet loss.
public struct SMNDNSQuality: Codable {
    public let dnsName: String?
    public let dnsIP: String?
    public let packetsDropped: Double?
    public let numPacketsSent: Int?
    public let pingValues: [Double]?
    public let isSubscriberRouter: Bool?
    public let jitter: Double?
    public let averagePingTime: Double?
    public let connectionQualityColor: SMNQualityColor?
    public let pingQuality: String?
    public let packetLossQuality: String?
    public let pingQualityColor: String?
    public let packetLossQualityColor: String?
    public let layerRanking: Int?

    enum CodingKeys: String, CodingKey {
        case jitter
        case dnsName = "dns_name"
        case dnsIP = "dns_ip"
        case packetsDropped = "packets_dropped"
        case numPacketsSent = "num_packets_sent"
        case pingValues = "ping_values"
        case isSubscriberRouter = "is_subscriber_router"
        case averagePingTime = "average_ping_time"
        case connectionQualityColor = "connection_quality_color"
        case pingQuality = "ping_quality"
        case packetLossQuality = "packet_loss_quality"
        case pingQualityColor = "ping_quality_color"
        case packetLossQualityColor = "packet_loss_quality_color"
        case layerRanking = "layer_ranking"
    }
}

/// Raw traceroute, passed through unmodified from the request.
public struct SMNTracerouteResultEntry: Codable {
    public let dnsDestinationIP: String?
    public let hops: [SMNTracerouteHop]?

    enum CodingKeys: String, CodingKey {
        case hops
        case dnsDestinationIP = "dns_destination_ip"
    }
}

/// `rttValues` are integers in milliseconds. `dnsName` is nullable.
public struct SMNTracerouteHop: Codable {
    public let dnsIP: String?
    public let dnsName: String?
    public let rttValues: [Int]?

    enum CodingKeys: String, CodingKey {
        case dnsIP = "dns_ip"
        case dnsName = "dns_name"
        case rttValues = "rtt_values"
    }
}

/// A report recommendation.
///
/// NOTE the field names differ from `SMNReportAlert`: actions use `action_*`,
/// alerts use `alert_*`. They are not `type` / `message`, and the two types are
/// not interchangeable.
///
/// `actionType` is deliberately a String, not an enum — members are added
/// without an API version bump. Branch on `actionType`; never match on
/// `actionValue`, which is a display string, sometimes templated at runtime.
public struct SMNReportAction: Codable {
    public let actionType: String?
    public let actionValue: String?

    enum CodingKeys: String, CodingKey {
        case actionType = "action_type"
        case actionValue = "action_value"
    }
}

/// What the customer is advised to do after a scan: one of the backend's recommended actions.
///
/// `SMNReportPayload.recommendedActions` lists them most urgent first (the report page shows the first). Each
/// text comes in every language the backend has, keyed by language code (`en`, `ar`), so an app picks one and
/// needs no copy of its own; fall back to `en` when the language it wants is missing.
///
/// `key` is a stable identifier (`delay_and_loss`, `weak_wifi_with_loss`, ...): branch on it, never on a text.
/// `priority` is 1 (most urgent) to 3. `technicalState` is a short English description for support staff, not
/// for the customer.
public struct SMNRecommendedAction: Codable {
    public let key: String?
    public let priority: Int?
    public let technicalState: String?
    public let title: [String: String]?
    public let message: [String: String]?
    public let recommendedAction: [String: String]?

    enum CodingKeys: String, CodingKey {
        case key, priority, title, message
        case technicalState = "technical_state"
        case recommendedAction = "recommended_action"
    }
}
