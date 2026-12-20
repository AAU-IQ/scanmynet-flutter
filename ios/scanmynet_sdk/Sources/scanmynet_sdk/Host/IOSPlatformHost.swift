import CoreLocation
import Foundation
import NetworkExtension
import os
import UIKit

/// What the shared Rust core (scanmynet-core) needs from iOS: only what the OS gates. Every
/// measurement runs in the core. The core calls these on its own blocking threads, never the main
/// thread, so blocking briefly on an Apple API is fine; every method degrades to nil/empty.
final class IOSPlatformHost: PlatformHost {

    static let shared = IOSPlatformHost()

    private let log = OSLog(subsystem: "com.creativeadvtech.scanmynet", category: "core")

    func log(level: LogLevel, message: String) {
        let type: OSLogType
        switch level {
        case .debug: type = .debug
        case .info: type = .info
        case .warn: type = .default
        case .error: type = .error
        }
        os_log("%{public}@", log: log, type: type, message)
    }

    func networkSnapshot() -> NetworkSnapshot {
        let (ip, prefix) = Self.wifiIPv4AndPrefix()
        let (ssid, bssid) = Self.currentWifi()
        // iOS gives apps no RSSI, channel, link speed or DHCP state (PRD §8): those stay nil and
        // the report omits them, as it always has on iOS.
        return NetworkSnapshot(
            localIpv4: ip,
            prefixLength: prefix,
            gatewayIpv4: RouteTable.defaultGateway(),
            localMac: nil,
            ssid: ssid,
            bssid: bssid,
            rssiDbm: nil,
            frequencyMhz: nil,
            linkSpeedMbps: nil,
            wifiStandard: nil,
            security: nil,
            ipAssignedViaDhcp: nil,
            maxLinkSpeed: nil,
            deviceName: Self.deviceName
        )
    }

    /// "iPhone" on iOS 16+ unless the app holds the user-assigned-device-name entitlement.
    private static var deviceName: String? {
        if Thread.isMainThread { return UIDevice.current.name }
        return DispatchQueue.main.sync { UIDevice.current.name }
    }

    /// iOS offers apps no scan of nearby networks.
    func wifiScan() -> [WifiScanEntry] { [] }

    func location() -> DeviceLocation? {
        OneShotLocation().fetch(timeout: 15)
    }

    func interfaceCounters() -> InterfaceCounters? {
        let total = InterfaceCountersReader.total()
        return InterfaceCounters(rxBytes: total.received, txBytes: total.sent)
    }

    /// iOS needs no multicast lock; the multicast entitlement covers SSDP and mDNS.
    func setMulticastEnabled(enabled: Bool) {}

    // MARK: - Helpers

    /// SSID and BSSID of the joined network. Needs location authorization and the Access WiFi
    /// Information entitlement; nil otherwise.
    private static func currentWifi() -> (String?, String?) {
        guard #available(iOS 14.0, *) else { return (nil, nil) }
        var result: (String?, String?) = (nil, nil)
        let done = DispatchSemaphore(value: 0)
        NEHotspotNetwork.fetchCurrent { network in
            result = ((network?.ssid).nonBlank, (network?.bssid).nonBlank)
            done.signal()
        }
        _ = done.wait(timeout: .now() + 3)
        return result
    }

    private static func wifiIPv4AndPrefix() -> (String?, UInt8?) {
        var head: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&head) == 0, let first = head else { return (nil, nil) }
        defer { freeifaddrs(head) }
        var pointer: UnsafeMutablePointer<ifaddrs>? = first
        while let current = pointer {
            defer { pointer = current.pointee.ifa_next }
            let ifa = current.pointee
            guard let addr = ifa.ifa_addr, addr.pointee.sa_family == sa_family_t(AF_INET),
                  String(cString: ifa.ifa_name) == "en0" else { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            getnameinfo(addr, socklen_t(addr.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST)
            var prefix: UInt8?
            if let mask = ifa.ifa_netmask {
                prefix = mask.withMemoryRebound(to: sockaddr_in.self, capacity: 1) {
                    UInt8(UInt32(bigEndian: $0.pointee.sin_addr.s_addr).nonzeroBitCount)
                }
            }
            return (Optional(String(cString: host)).nonBlank, prefix)
        }
        return (nil, nil)
    }
}

/// One location fix plus its reverse-geocoded country/region, waited for synchronously.
private final class OneShotLocation: NSObject, CLLocationManagerDelegate {
    private var manager: CLLocationManager?
    private var fix: CLLocation?
    private let done = DispatchSemaphore(value: 0)

    func fetch(timeout: TimeInterval) -> DeviceLocation? {
        DispatchQueue.main.async {
            let manager = CLLocationManager()
            manager.delegate = self
            manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
            self.manager = manager
            let status: CLAuthorizationStatus
            if #available(iOS 14.0, *) { status = manager.authorizationStatus } else { status = CLLocationManager.authorizationStatus() }
            switch status {
            case .authorizedAlways, .authorizedWhenInUse:
                manager.requestLocation()
            case .notDetermined:
                // Ask, then carry on from locationManagerDidChangeAuthorization once answered.
                manager.requestWhenInUseAuthorization()
            default:
                self.done.signal()
            }
        }
        _ = done.wait(timeout: .now() + timeout)
        DispatchQueue.main.async { self.manager?.delegate = nil; self.manager = nil }
        guard let fix = fix else { return nil }

        var country: String?
        var region: String?
        let geocoded = DispatchSemaphore(value: 0)
        CLGeocoder().reverseGeocodeLocation(fix) { placemarks, _ in
            country = placemarks?.first?.country
            region = placemarks?.first?.administrativeArea
            geocoded.signal()
        }
        _ = geocoded.wait(timeout: .now() + 8)
        return DeviceLocation(latitude: fix.coordinate.latitude, longitude: fix.coordinate.longitude,
                              country: country, region: region)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard fix == nil, let last = locations.last else { return }
        fix = last
        done.signal()
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        done.signal()
    }

    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        switch status {
        case .authorizedAlways, .authorizedWhenInUse: manager.requestLocation()
        case .notDetermined: break
        default: done.signal()
        }
    }
}

/// Raises the two permission prompts the scan depends on as early as possible, as the SDK always
/// did when a `ScanMyNetManager` was created: location (without it iOS hides the SSID/BSSID and
/// GPS) and Local Network (without it multicast SSDP/mDNS fails with "No route to host").
final class PermissionPrimer: NSObject, CLLocationManagerDelegate {

    static let shared = PermissionPrimer()

    private var manager: CLLocationManager?

    func prime() {
        DispatchQueue.main.async {
            if self.manager == nil {
                let manager = CLLocationManager()
                manager.delegate = self
                self.manager = manager
            }
            let status: CLAuthorizationStatus
            if #available(iOS 14.0, *) { status = self.manager!.authorizationStatus } else { status = CLLocationManager.authorizationStatus() }
            if status == .notDetermined {
                self.manager?.requestWhenInUseAuthorization()
            }
            // Resolving the host name touches the local network, which raises iOS's Local Network
            // prompt now rather than on the scan's first multicast packet.
            DispatchQueue.global(qos: .utility).async { _ = ProcessInfo.processInfo.hostName }
        }
    }
}
