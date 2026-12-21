import Foundation

/// The full report payload returned alongside the hosted report URL.
///
/// All 15 section keys are always present in the JSON, but every one is
/// modelled optional: the parent `report` object itself is optional, and an
/// absent parent makes every child absent.
///
/// Two more keys, `recommendedActions` and `noInstructions`, are what the customer's report page shows under
/// the overall status. They are in this response only, not in a stored report, and an older backend does not
/// send them (both read as nil).
///
/// This mirrors the frontend contract and evolves with it — it is NOT a stable
/// versioned schema.
public struct SMNReportPayload: Codable {
    public let customerDetails: SMNCustomerDetails?
    public let sdkDetails: SMNSDKDetails?
    public let routerUsageDuringScan: SMNRouterUsage?
    public let customerInternetSpeed: SMNInternetSpeed?
    public let basicConnectivity: SMNBasicConnectivity?
    public let localConnectedDevices: [SMNLocalConnectedDevice]?
    public let customerRouterDetails: SMNCustomerRouterDetails?
    public let networkTopology: SMNNetworkTopology?
    public let userWifiNetwork: SMNWifiNetworkResult?
    public let networkCongestion: SMNNetworkCongestion?
    public let connectionQuality: [SMNDNSQuality]?
    public let traceroute: [SMNTracerouteResultEntry]?
    public let alerts: [SMNReportAlert]?
    public let actions: [SMNReportAction]?
    public let incompleteAnalysis: Bool?
    /// The customer's advice, most urgent first; empty when the scan found nothing to act on.
    public let recommendedActions: [SMNRecommendedAction]?
    /// "No instructions" by language (`en`, `ar`) when the overall status is Good and there is no action to
    /// show, else nil. Show it in place of the advice. An action is never hidden by a Good status.
    public let noInstructions: [String: String]?

    enum CodingKeys: String, CodingKey {
        case traceroute, alerts, actions
        case customerDetails = "customer_details"
        case sdkDetails = "sdk_details"
        case routerUsageDuringScan = "router_usage_during_scan"
        case customerInternetSpeed = "customer_internet_speed"
        case basicConnectivity = "basic_connectivity"
        case localConnectedDevices = "local_connected_devices"
        case customerRouterDetails = "customer_router_details"
        case networkTopology = "network_topology"
        case userWifiNetwork = "user_wifi_network"
        case networkCongestion = "network_congestion"
        case connectionQuality = "connection_quality"
        case incompleteAnalysis = "incomplete_analysis"
        case recommendedActions = "recommended_actions"
        case noInstructions = "no_instructions"
    }
}
