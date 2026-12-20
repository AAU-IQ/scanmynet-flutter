import Foundation

/// Swift face of `SMNRouteTable`.
///
/// The lookup itself is in Objective-C: <net/route.h> is not modularised in the
/// iOS SDK, so `rt_msghdr` and the RTAX_* constants cannot be reached from
/// Swift. A copy of route.h sits next to the Objective-C file.
enum RouteTable {

    /// The IPv4 address of the default route, or nil when there is no default
    /// route.
    ///
    /// This is how the router is identified. It cannot be discovered over UPnP:
    /// plenty of gateways - including the one this was written against - answer
    /// no SSDP at all.
    static func defaultGateway() -> String? {
        SMNRouteTable.defaultGateway()
    }
}
