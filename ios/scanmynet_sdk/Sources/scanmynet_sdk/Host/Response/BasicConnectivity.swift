import Foundation

/// An `Int` the backend serializes inconsistently: sometimes a JSON number,
/// sometimes a numeric string (`"20"`). Gson on Android coerces both
/// transparently; `JSONDecoder` does not, and a typeMismatch inside `report`
/// used to fail the entire submission. Unparseable values decode as `nil`
/// instead of throwing.
struct SMNFlexibleInt: Decodable {
    let value: Int?

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let int = try? container.decode(Int.self) {
            value = int
        } else if let string = try? container.decode(String.self) {
            value = Int(string)
        } else if let double = try? container.decode(Double.self) {
            value = Int(double)
        } else {
            value = nil
        }
    }
}

extension KeyedDecodingContainer {
    /// `decodeIfPresent(Int.self)` that also accepts numeric strings.
    func flexibleInt(forKey key: Key) -> Int? {
        (try? decodeIfPresent(SMNFlexibleInt.self, forKey: key))??.value
    }

    /// `decodeIfPresent([Int].self)` that also accepts numeric-string elements.
    func flexibleIntArray(forKey key: Key) -> [Int]? {
        ((try? decodeIfPresent([SMNFlexibleInt].self, forKey: key)) ?? nil)?.compactMap { $0.value }
    }
}

/// Firewall, port, DNS and multicast checks.
///
/// `servers`, `udp` and `tcp` list the *blocked* server names and port numbers.
/// The backend sends `udp`/`tcp` port numbers as STRINGS (`["20", "21", …]`),
/// so they are decoded via `SMNFlexibleInt`.
///
/// `alerts` is ALWAYS an empty array — real alerts are promoted to the
/// top-level `report.alerts`. Modelled only so the field is accounted for; do
/// not read it.
public struct SMNBasicConnectivity: Codable {
    public let ipAssignedViaDHCP: Bool?
    public let serverConnectivity: [SMNServerConnectivityResult]?
    public let portChecks: [SMNPortCheckResult]?
    public let dnsLookup: [SMNDNSLookupResult]?
    public let summary: SMNConnectivitySummary?
    public let servers: [String]?
    public let udp: [Int]?
    public let tcp: [Int]?
    public let firewall: SMNToggleState?
    public let clientIsolation: SMNToggleState?
    public let multicast: SMNToggleState?
    public let alerts: [SMNReportAlert]?

    enum CodingKeys: String, CodingKey {
        case summary, servers, udp, tcp, firewall, multicast, alerts
        case ipAssignedViaDHCP = "ip_assigned_via_dhcp"
        case serverConnectivity = "server_connectivity"
        case portChecks = "port_checks"
        case dnsLookup = "dns_lookup"
        case clientIsolation = "client_isolation"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        ipAssignedViaDHCP = try container.decodeIfPresent(Bool.self, forKey: .ipAssignedViaDHCP)
        serverConnectivity = try container.decodeIfPresent([SMNServerConnectivityResult].self, forKey: .serverConnectivity)
        portChecks = try container.decodeIfPresent([SMNPortCheckResult].self, forKey: .portChecks)
        dnsLookup = try container.decodeIfPresent([SMNDNSLookupResult].self, forKey: .dnsLookup)
        summary = try container.decodeIfPresent(SMNConnectivitySummary.self, forKey: .summary)
        servers = try container.decodeIfPresent([String].self, forKey: .servers)
        udp = container.flexibleIntArray(forKey: .udp)
        tcp = container.flexibleIntArray(forKey: .tcp)
        firewall = try container.decodeIfPresent(SMNToggleState.self, forKey: .firewall)
        clientIsolation = try container.decodeIfPresent(SMNToggleState.self, forKey: .clientIsolation)
        multicast = try container.decodeIfPresent(SMNToggleState.self, forKey: .multicast)
        alerts = try container.decodeIfPresent([SMNReportAlert].self, forKey: .alerts)
    }
}

/// One reachability probe result.
public struct SMNServerConnectivityResult: Codable {
    public let name: String?
    public let serverStatus: Bool?

    enum CodingKeys: String, CodingKey {
        case name
        case serverStatus = "server_status"
    }
}

/// One port probe result. `port` arrives as a numeric string (`"20"`).
public struct SMNPortCheckResult: Codable {
    public let port: Int?
    public let portType: String?
    public let description: String?
    public let portStatus: Bool?

    enum CodingKeys: String, CodingKey {
        case port, description
        case portType = "port_type"
        case portStatus = "port_status"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        port = container.flexibleInt(forKey: .port)
        portType = try container.decodeIfPresent(String.self, forKey: .portType)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        portStatus = try container.decodeIfPresent(Bool.self, forKey: .portStatus)
    }
}

/// One DNS resolution result.
public struct SMNDNSLookupResult: Codable {
    public let dnsIP: String?
    public let alias: String?
    public let reverseDNS: String?

    enum CodingKeys: String, CodingKey {
        case alias
        case dnsIP = "dns_ip"
        case reverseDNS = "reverse_dns"
    }
}

/// Roll-up of the three checks above.
///
/// The three entries do NOT share a type: `serverConnectivity` and `portChecks`
/// are `{status, color}` objects, while `dnsLookup` is a plain array of alias
/// strings.
public struct SMNConnectivitySummary: Codable {
    public let serverConnectivity: SMNStatusColor?
    public let portChecks: SMNStatusColor?
    public let dnsLookup: [String]?

    enum CodingKeys: String, CodingKey {
        case serverConnectivity = "server_connectivity"
        case portChecks = "port_checks"
        case dnsLookup = "dns_lookup"
    }
}

/// A `{status, color}` roll-up pair.
public struct SMNStatusColor: Codable {
    public let status: String?
    public let color: String?
}

/// Firewall / client-isolation / multicast state.
///
/// `value` is the STRING `"Enabled"` or `"Disabled"`, never a boolean. The whole
/// object is `{}` when the state could not be determined.
///
/// `alerts` is an ALERT OBJECT or `{}` — not an array. `clientIsolation` and
/// `multicast` carry the key only when an alert applies.
public struct SMNToggleState: Codable {
    public let value: String?
    public let color: String?
    public let status: String?
    public let alerts: SMNReportAlert?
}

/// A report alert.
///
/// `alertType` is deliberately a String, not an enum — the backend adds members
/// without an API version bump, and a RawRepresentable enum would throw on an
/// unknown value. Branch on `alertType`; never match on `alertValue`, which is a
/// display-ready English string, sometimes templated at runtime.
public struct SMNReportAlert: Codable {
    public let alertType: String?
    public let alertValue: String?

    enum CodingKeys: String, CodingKey {
        case alertType = "alert_type"
        case alertValue = "alert_value"
    }
}
