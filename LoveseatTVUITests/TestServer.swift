// UI automation has no Swift Testing form, so this target uses XCTest. Nothing else here does.
import Foundation

/// Where the test server (Support/health-server.py) listens. The runner passes the values
/// through `TEST_RUNNER_`-prefixed variables to `xcodebuild`, which strips the prefix, e.g.
///
///     TEST_RUNNER_TEST_SERVER=127.0.0.1:18080 TEST_RUNNER_TEST_SERVER_LAN=192.168.1.20:18080 \
///     TEST_RUNNER_TEST_SERVER_MDNS=my-mac.local:18080 xcodebuild test ...
///
/// With no `TEST_SERVER`, the default is `127.0.0.1:18080`. The LAN and `.local` values are only
/// needed by `PlainHTTPUITests`, which skips without them.
enum TestServer {
    private static func value(_ name: String) -> String? {
        let text = ProcessInfo.processInfo.environment[name]
        return text?.isEmpty == false ? text : nil
    }

    /// `host:port` of the server on the loopback address.
    static var loopback: String { value("TEST_SERVER") ?? "127.0.0.1:18080" }
    /// `host:port` of the server on the Mac's LAN address.
    static var lan: String? { value("TEST_SERVER_LAN") }
    /// `host:port` of the server on the Mac's `.local` name.
    static var mdns: String? { value("TEST_SERVER_MDNS") }

    /// The routes the server answers (see health-server.py).
    enum Route: String {
        case ok, unavailable, incompatible, html, slow
    }

    static func address(_ route: Route, host: String = loopback, scheme: String = "") -> String {
        "\(scheme)\(host)/\(route.rawValue)"
    }

    /// A loopback port with nothing listening on it.
    static let closedPort = "127.0.0.1:1"

    /// The `https://` address of the closed port: unreachable, with no plain-HTTP offer.
    static let closedHTTPSAddress = "https://\(closedPort)"
}
