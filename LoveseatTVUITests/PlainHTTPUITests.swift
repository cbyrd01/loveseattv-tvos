// UI automation has no Swift Testing form, so this target uses XCTest. Nothing else here does.
import XCTest

/// Task 8: which plain `http://` addresses App Transport Security lets through. The expected
/// outcome comes from `TEST_RUNNER_EXPECT_HTTP` (`found` or `blocked`) so one run with no ATS key
/// in Info.plist and one with `NSAllowsLocalNetworking` can each be asserted.
final class PlainHTTPUITests: LoveseatUITestCase {
    private enum Outcome: String {
        case found, blocked
    }

    private var expected: Outcome? {
        ProcessInfo.processInfo.environment["EXPECT_HTTP"].flatMap(Outcome.init(rawValue:))
    }

    /// Types `http://<host>/ok` and waits for the screen it reaches.
    @MainActor
    private func check(host: String, name: String) throws {
        let expected = try XCTUnwrap(expected, "set TEST_RUNNER_EXPECT_HTTP=found|blocked")
        launchAndSubmit(TestServer.address(.ok, host: host, scheme: "http://"))
        let reached = app.staticTexts.matching(
            NSPredicate(
                format: "label BEGINSWITH 'Found it' OR label BEGINSWITH 'Check your server'"
                    + " OR label BEGINSWITH 'Couldn'")
        ).firstMatch
        XCTAssertTrue(reached.waitForExistence(timeout: 30), "a result screen")
        let outcome: Outcome = reached.label.hasPrefix("Found it") ? .found : .blocked
        snap("15 plain http \(name): \(reached.label)")
        XCTAssertEqual(outcome, expected, "\(name) outcome")
        if outcome == .blocked {
            attachTree("plain http \(name) tree")
        }
    }

    @MainActor
    func testLoopback() throws {
        try check(host: TestServer.loopback, name: "loopback")
    }

    @MainActor
    func testLANAddress() throws {
        let host = try XCTUnwrap(TestServer.lan, "set TEST_RUNNER_TEST_SERVER_LAN")
        try check(host: host, name: "LAN IP")
    }

    @MainActor
    func testLocalName() throws {
        let host = try XCTUnwrap(TestServer.mdns, "set TEST_RUNNER_TEST_SERVER_MDNS")
        try check(host: host, name: "local name")
    }
}
