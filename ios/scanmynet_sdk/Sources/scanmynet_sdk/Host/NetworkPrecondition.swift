import Foundation
import Network

// MARK: - Network precondition

/// The outcome of the checks that run before a scan starts. Mirrors Android's `PreconditionResult`.
enum PreconditionResult: Equatable {
    case allowed
    case blocked(ScanPreconditionError)
}

/// Refuses a scan that can only hang: one started on 4G, or on a network that is not Al-Watani's.
///
/// Same policy as Android's `NetworkPrecondition`: refuse only on positive evidence. A backend that
/// errors, does not answer within `serverCheckTimeout`, or has not been configured with Al-Watani's
/// ranges (it answers `null`) lets the scan through, so a customer is never turned away because of
/// our own outage.
enum NetworkPrecondition {

    static let serverCheckTimeout: TimeInterval = 5

    /// The whole policy, kept free of I/O so it can be exercised on its own.
    static func evaluate(onWiFi: Bool, serverSaysAlWatani: Bool?) -> PreconditionResult {
        if !onWiFi { return .blocked(.notOnWiFi) }
        if serverSaysAlWatani == false { return .blocked(.notAlWatani) }
        return .allowed
    }

    /// Runs the checks and calls `completion` exactly once, on the main queue.
    static func check(env: Environment,
                      apiKey: String,
                      completion: @escaping (PreconditionResult) -> Void) {
        currentlyOnWiFi { onWiFi in
            guard onWiFi else {
                // Not on Wi-Fi: there is nothing to ask the backend.
                DispatchQueue.main.async { completion(evaluate(onWiFi: false, serverSaysAlWatani: nil)) }
                return
            }
            askServer(env: env, apiKey: apiKey) { verdict in
                completion(evaluate(onWiFi: true, serverSaysAlWatani: verdict))
            }
        }
    }

    /// `GET /network/check` -> `data.is_al_watani`. `nil` means the backend could not tell, or did not
    /// answer in time. Calls `completion` once, on the main queue.
    static func askServer(env: Environment,
                          apiKey: String,
                          completion: @escaping (Bool?) -> Void) {
        let answer = OneShot<Bool?>(completion)

        // The request timeout is an idle timeout, so a server that trickles bytes could outlast it.
        // This deadline is the real bound.
        DispatchQueue.main.asyncAfter(deadline: .now() + serverCheckTimeout) { answer.send(nil) }

        guard let url = URL(string: "\(env.url)/network/check") else {
            DispatchQueue.main.async { answer.send(nil) }
            return
        }
        var request = URLRequest(url: url, timeoutInterval: serverCheckTimeout)
        request.setValue(apiKey, forHTTPHeaderField: "api-key")
        // Any answer with a body is read, whatever its status, and anything that is not a clear
        // verdict is nil.
        URLSession.shared.dataTask(with: request) { data, _, _ in
            let verdict = data.flatMap(parseVerdict)
            DispatchQueue.main.async { answer.send(verdict) }
        }.resume()
    }

    /// `{"data": {"is_al_watani": true | false | null}}` -> `true | false | nil`. Anything else is
    /// `nil`: an unexpected body must never block a scan.
    static func parseVerdict(_ data: Data) -> Bool? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let payload = json["data"] as? [String: Any] else { return nil }
        return payload["is_al_watani"] as? Bool
    }

    /// Whether the device's current network path is Wi-Fi. The first path update arrives promptly.
    static func currentlyOnWiFi(_ completion: @escaping (Bool) -> Void) {
        let monitor = NWPathMonitor()
        let answer = OneShot<Bool>(completion)
        monitor.pathUpdateHandler = { path in
            monitor.cancel()
            monitor.pathUpdateHandler = nil  // breaks the monitor <-> handler cycle
            answer.send(path.status == .satisfied && path.usesInterfaceType(.wifi))
        }
        monitor.start(queue: DispatchQueue(label: "com.creativeadvtech.scanmynet.precondition"))
    }
}

/// Delivers a value at most once, whichever of several racing sources gets there first (a response
/// and its deadline, or repeated path updates). Lock-based so it can be shared with `@Sendable`
/// closures, which may not mutate a captured `var`.
private final class OneShot<Value>: @unchecked Sendable {
    private let lock = NSLock()
    private var delivered = false
    private let deliver: (Value) -> Void

    init(_ deliver: @escaping (Value) -> Void) {
        self.deliver = deliver
    }

    func send(_ value: Value) {
        lock.lock()
        let first = !delivered
        delivered = true
        lock.unlock()
        if first { deliver(value) }
    }
}
