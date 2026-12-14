// UI automation has no Swift Testing form, so this target uses XCTest. Nothing else here does.
import XCTest

/// Which plain `http://` addresses (loopback, the LAN IP, a `.local` name) App Transport
/// Security lets through. The expected outcome comes from `TEST_RUNNER_EXPECT_HTTP` (`found` or
/// `blocked`) so one run with no ATS key in Info.plist and one with `NSAllowsLocalNetworking`
/// can each be asserted. Without it, and without the address variables, these tests skip.
final class PlainHTTPUITests: LoveseatUITestCase {
    private enum Outcome: String {
        case found, blocked
    }

    private var expected: Outcome? {
        ProcessInfo.processInfo.environment["EXPECT_HTTP"].flatMap(Outcome.init(rawValue:))
    }

    /// Types `http://<host>/ok`, then waits for "Found it" or, when blocked expected, for the
    /// ATS-blocked message.
    @MainActor
    private func check(host: String, name: String) throws {
        guard let expected else { throw XCTSkip("TEST_RUNNER_EXPECT_HTTP=found|blocked is not set") }
        launchAndSubmit(TestServer.address(.ok, host: host, scheme: "http://"))
        switch expected {
        case .found:
            waitFor(ScreenText.foundIt, timeout: 30)
        case .blocked:
            waitFor(ScreenText.blockedHTTP, timeout: 30)
        }
        snap("18 plain http \(name), \(expected.rawValue)")
    }

    @MainActor
    func testLoopback() throws {
        try check(host: TestServer.loopback, name: "loopback")
    }

    @MainActor
    func testLANAddress() throws {
        guard let host = TestServer.lan else { throw XCTSkip("TEST_RUNNER_TEST_SERVER_LAN is not set") }
        try check(host: host, name: "LAN IP")
    }

    @MainActor
    func testLocalName() throws {
        guard let host = TestServer.mdns else { throw XCTSkip("TEST_RUNNER_TEST_SERVER_MDNS is not set") }
        try check(host: host, name: "local name")
    }
}
