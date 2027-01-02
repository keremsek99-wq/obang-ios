import Foundation
import ObangKit

/// Anonymous funnel counts, same design as Kvi and Pashmak (telemetry-worker/README.md): an event name with the app
/// version, the region and language from the phone's settings, the distribution and the day. No identifier, and
/// never the learner's name. Sending is off when `ObangFunnelEndpoint` in Info.plist is empty. A DEBUG build sends
/// nothing unless it is launched with `-obangFunnelDebug YES`, and then its counts are marked `env=debug`.
/// With `-obangFunnelCapture YES` a DEBUG build writes the counts to a file and posts nothing.
/// TestFlight installs are marked `env=testflight`.
enum Telemetry {
    static func record(_ event: FunnelEvent) {
        Task { await log.record(event) }
    }

    /// First launch of this install, and at most one open per UTC day. Both no-op once they have been counted.
    /// Also retries anything an earlier launch could not send.
    static func noteActive() {
        record(.firstLaunch)
        record(.appOpen)
        Task { await log.flush() }
    }

    static func source(_ context: PaywallContext) -> String {
        switch context {
        case .afterFirst: return FunnelSource.first
        case .afterSecond: return FunnelSource.second
        case .gate: return FunnelSource.gate
        case .map: return FunnelSource.map
        }
    }

    private static let log: FunnelLog = {
        let raw = Bundle.main.object(forInfoDictionaryKey: "ObangFunnelEndpoint") as? String
        let endpoint = FunnelEndpoint.url(from: raw)
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        #if DEBUG
        // The end-to-end tests keep the counts in a file instead of posting them (TestHooks.swift).
        let captured = TestHooks.capturesFunnel && Demo.screen == nil
        let transport: any FunnelTransport = captured ? CapturingFunnelTransport() : URLSessionFunnelTransport()
        #else
        let captured = false
        let transport: any FunnelTransport = URLSessionFunnelTransport()
        #endif
        return FunnelLog(
            endpoint: endpoint,
            enabled: endpoint != nil && (sendingAllowed || captured),
            context: { context() },
            store: FileFunnelStore(url: dir.appendingPathComponent("funnel.json")),
            transport: transport
        )
    }()

    private static var sendingAllowed: Bool {
        #if DEBUG
        // Screenshot runs never send.
        if Demo.screen != nil { return false }
        return UserDefaults.standard.bool(forKey: "obangFunnelDebug")
        #else
        return true
        #endif
    }

    private static func context() -> FunnelContext {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        #if DEBUG
        let distribution = "debug"
        #else
        // TestFlight installs carry a sandbox receipt; App Store installs do not.
        let sandbox = Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        let distribution = sandbox ? "testflight" : "appstore"
        #endif
        return FunnelContext(
            version: version,
            region: Locale.current.region?.identifier,
            language: L.isSpanish ? "es" : "en",
            env: distribution,
            day: FunnelDimensions.utcDay(Date())
        )
    }
}

private struct URLSessionFunnelTransport: FunnelTransport {
    func send(_ body: Data, to endpoint: URL) async -> FunnelSendResult {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        request.timeoutInterval = 15
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { return .retry }
            if (200..<300).contains(http.statusCode) { return .accepted }
            // A refused body will never succeed; a busy or broken server might.
            if http.statusCode == 429 || (500..<600).contains(http.statusCode) { return .retry }
            return .rejected
        } catch {
            return .retry
        }
    }
}
