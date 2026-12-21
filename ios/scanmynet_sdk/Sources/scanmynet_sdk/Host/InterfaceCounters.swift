import Foundation

/// Bytes the device's network interfaces have carried since boot.
///
/// Android reports `network_usage_down` / `network_usage_up` as the traffic that
/// moved while the scan was running - TrafficStats' totals at the end minus a
/// snapshot taken at the start. iOS has no TrafficStats, but the same counters
/// are in the `if_data` attached to every AF_LINK entry getifaddrs returns, so
/// the same subtraction works.
enum InterfaceCountersReader {

    struct Bytes {
        var received: UInt64 = 0
        var sent: UInt64 = 0
    }

    /// Every interface added together, matching TrafficStats.getTotalRxBytes()
    /// rather than a single interface. Loopback is left out: it carries no
    /// traffic that reaches the network, and Android's totals do not count it.
    static func total() -> Bytes {
        var total = Bytes()

        var head: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&head) == 0 else { return total }
        defer { freeifaddrs(head) }

        var pointer = head
        while let current = pointer {
            defer { pointer = current.pointee.ifa_next }

            guard let address = current.pointee.ifa_addr,
                  address.pointee.sa_family == UInt8(AF_LINK),
                  let rawName = current.pointee.ifa_name,
                  let name = String(cString: rawName, encoding: .utf8),
                  name != "lo0",
                  let data = current.pointee.ifa_data else { continue }

            let stats = data.assumingMemoryBound(to: if_data.self).pointee
            total.received += UInt64(stats.ifi_ibytes)
            total.sent += UInt64(stats.ifi_obytes)
        }

        return total
    }

    /// Traffic carried since [start].
    ///
    /// `if_data`'s counters are 32-bit on Darwin and wrap at 4GB, and an
    /// interface going down resets them, so an end lower than the start is not
    /// an error - it just means the difference is unknowable. Reported as zero
    /// rather than as an enormous number.
    static func consumed(since start: Bytes) -> Bytes {
        let now = total()
        return Bytes(
            received: now.received >= start.received ? now.received - start.received : 0,
            sent: now.sent >= start.sent ? now.sent - start.sent : 0
        )
    }
}
