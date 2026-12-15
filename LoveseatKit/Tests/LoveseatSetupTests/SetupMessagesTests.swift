import Foundation
import Testing

@testable import LoveseatAPI
@testable import LoveseatSetup

struct SetupMessagesTests {
    private func text(_ resource: LocalizedStringResource) -> String {
        String(localized: resource)
    }

    private func address(_ text: String) throws -> ServerAddress {
        try #require(AddressParser.candidates(from: text).first)
    }

    private func health(_ version: String, status: String = "ok") -> Health {
        Health(status: status, name: "loveseattv-server", version: version)
    }

    @Test(arguments: [
        (AddressError.empty, "Enter your server's address."),
        (.unsupportedScheme, "Use an address that starts with https:// or http://."),
        (.credentialsNotAllowed, "Leave the username and password out of the address."),
        (.invalid, "That doesn't look like a server address. Check it, then try again."),
        (
            .malformedScheme,
            "Check the start of the address. It should begin with http:// or https://, or leave that part out."
        ),
    ])
    func addressErrors(error: AddressError, expected: String) {
        #expect(text(SetupMessages.text(for: .address(error))) == expected)
    }

    @Test(arguments: [Unreachable.timedOut, .cannotConnect, .secureConnectionFailed, .other])
    func generalUnreachable(reason: Unreachable) throws {
        let failure = SetupFailure.check(try address("https://nas.local"), .unreachable(reason))
        #expect(
            text(SetupMessages.text(for: failure))
                == "Can't reach your server. Check that it's on, then try again.")
    }

    @Test func tailscaleHostGetsTheTailscaleHint() throws {
        let failure = SetupFailure.check(
            try address("https://box.tail1234.ts.net"), .unreachable(.cannotConnect))
        #expect(
            text(SetupMessages.text(for: failure))
                == "Can't reach your server. Check that it's on, then try again. "
                + "Check that Tailscale is connected on this Apple TV.")
    }

    @Test func hostThatMerelyEndsInTsNetTextGetsNoHint() throws {
        let failure = SetupFailure.check(
            try address("https://warts.net"), .unreachable(.cannotConnect))
        #expect(!text(SetupMessages.text(for: failure)).contains("Tailscale"))
    }

    @Test func insecureConnectionBlocked() throws {
        let failure = SetupFailure.check(
            try address("http://nas.local"), .unreachable(.insecureConnectionBlocked))
        #expect(
            text(SetupMessages.text(for: failure))
                == "This Apple TV won't use that address without encryption. Try its https:// address.")
    }

    @Test func certificateRejected() throws {
        let failure = SetupFailure.check(
            try address("https://nas.local"), .unreachable(.certificateRejected))
        #expect(
            text(SetupMessages.text(for: failure))
                == "Your server's certificate isn't trusted by this Apple TV. Fix the certificate, "
                + "or enter its http:// address to connect without encryption.")
    }

    @Test func gatewayError() throws {
        let failure = SetupFailure.check(
            try address("https://nas.local"), .unreachable(.gatewayError))
        #expect(
            text(SetupMessages.text(for: failure))
                == "Your address answered, but your server behind it didn't. Check that it's on, "
                + "then try again.")
        #expect(String(localized: SetupMessages.title(for: failure)) == "Couldn't connect")
        #expect(SetupMessages.offersChangeAddress(for: failure))
        #expect(!SetupMessages.prefersChangeAddress(for: failure))
    }

    @Test func notLoveseatServer() throws {
        let failure = SetupFailure.check(try address("https://nas.local"), .notLoveseatServer)
        #expect(
            text(SetupMessages.text(for: failure))
                == "Something answered, but it isn't a LoveseatTV server. Check the address.")
    }

    @Test func unavailableNamesTheVersion() throws {
        let failure = SetupFailure.check(
            try address("https://nas.local"), .unavailable(health("0.1.2", status: "unavailable")))
        #expect(
            text(SetupMessages.text(for: failure))
                == "Your server (version 0.1.2) is on but not ready. Check its logs, then try again.")
    }

    @Test func incompatibleNamesBothVersions() throws {
        let failure = SetupFailure.check(
            try address("https://nas.local"), .incompatible(health("0.2.0")))
        #expect(
            text(SetupMessages.text(for: failure))
                == "Your server is version 0.2.0; this app needs 0.1. Update one of them to match.")
    }

    @Test func foundNamesTheVersion() {
        #expect(text(SetupMessages.found(version: "0.1.0")) == "Found your server, version 0.1.0.")
    }

    @Test func aServerCannotFloodTheScreenWithItsVersion() throws {
        let long = String(repeating: "9", count: 500)
        let failure = SetupFailure.check(
            try address("https://nas.local"), .incompatible(health(long)))
        #expect(text(SetupMessages.text(for: failure)).count < 120)
    }

    @Test func displayVersionCapsLength() {
        #expect(SetupMessages.displayVersion("0.1.0") == "0.1.0")
        let shown = SetupMessages.displayVersion(String(repeating: "9", count: 500))
        #expect(shown.count == SetupMessages.maxVersionLength + 1)
        #expect(shown.hasSuffix("…"))
    }

    @Test func displayVersionKeepsOnlyVersionCharacters() {
        #expect(SetupMessages.displayVersion("1.2.3-beta.1+build_7") == "1.2.3-beta.1+build_7")
        #expect(SetupMessages.displayVersion(String(repeating: "\n", count: 32) + "1.0") == "1.0")
        #expect(SetupMessages.displayVersion("\u{202E}1.0\u{200B}") == "1.0")
        let marks = String(repeating: "1\u{0301}\u{0301}\u{0301}", count: 32)
        #expect(
            SetupMessages.displayVersion(marks).unicodeScalars.count <= SetupMessages.maxVersionLength + 1)
        #expect(SetupMessages.displayVersion("\n\u{202E}") == "?")
    }

    @Test func displayNameStripsControlsAndBidiTrimsAndCaps() {
        #expect(SetupMessages.displayName("Living Room") == "Living Room")
        #expect(SetupMessages.displayName("  Den\n\u{202E}\u{0007} ") == "Den")
        #expect(SetupMessages.displayName("Caf\u{00E9} \u{1F4FA}") == "Caf\u{00E9} \u{1F4FA}")
        #expect(SetupMessages.displayName("") == nil)
        #expect(SetupMessages.displayName(" \n\u{200B}\u{202E} ") == nil)
        let long = String(repeating: "a", count: 70_000)
        #expect(SetupMessages.displayName(long)?.count == SetupMessages.maxNameLength)
    }

    @Test func displayNameCapsScalarsSoCombiningMarksCannotPass() throws {
        let stacked = "a" + String(repeating: "\u{0301}", count: 5_000)
        let shown = try #require(SetupMessages.displayName(stacked))
        #expect(shown.unicodeScalars.count <= 4 * SetupMessages.maxNameLength)
    }

    /// `#bundle` names the package's resource bundle by URL, so lookups don't depend on the bundle
    /// the toolchain picks for a bare literal.
    private func inPackageBundle(_ resource: LocalizedStringResource) -> Bool {
        if case .atURL = resource.bundle { return true }
        return false
    }

    @Test(arguments: [
        (
            "https://nas.local",
            "Couldn't find a server by that name. Check that it's on and that the address is right, then try again."
        ),
        (
            "https://box.tail1234.ts.net",
            "Couldn't find that Tailscale name. Check that Tailscale is connected on this Apple TV and that the address is right."
        ),
    ])
    func hostNotFound(at typed: String, says expected: String) throws {
        let failure = SetupFailure.check(try address(typed), .unreachable(.hostNotFound))
        #expect(text(SetupMessages.text(for: failure)) == expected)
        #expect(inPackageBundle(SetupMessages.text(for: failure)))
    }

    @Test func everyMessageResolvesInThePackageBundle() throws {
        let nas = try address("https://nas.local")
        #expect(inPackageBundle(SetupMessages.notEncrypted))
        #expect(inPackageBundle(SetupMessages.title(for: .address(.empty))))
        #expect(inPackageBundle(SetupMessages.title(for: .check(nas, .notLoveseatServer))))
        #expect(inPackageBundle(SetupMessages.title(for: .check(nas, .unreachable(.timedOut)))))
        let errors: [AddressError] = [
            .empty, .unsupportedScheme, .credentialsNotAllowed, .invalid, .malformedScheme,
        ]
        for error in errors {
            #expect(inPackageBundle(SetupMessages.text(for: .address(error))))
        }
    }

    @Test func titlesFollowTheCause() throws {
        let nas = try address("https://nas.local")
        func title(_ result: HealthCheckResult) -> String {
            String(localized: SetupMessages.title(for: .check(nas, result)))
        }
        #expect(title(.unreachable(.timedOut)) == "Couldn't connect")
        #expect(title(.unreachable(.insecureConnectionBlocked)) == "Couldn't connect")
        #expect(title(.unreachable(.hostNotFound)) == "Couldn't connect")
        #expect(title(.unreachable(.certificateRejected)) == "Check your server")
        #expect(title(.notLoveseatServer) == "Check your server")
        #expect(title(.unavailable(health("0.1.0", status: "unavailable"))) == "Check your server")
        #expect(title(.incompatible(health("0.2.0"))) == "Check your server")
        #expect(String(localized: SetupMessages.title(for: .address(.empty))) == "Find your server")
    }

    @Test func changeAddressIsOfferedWhenTheAddressOrServerIsTheProblem() throws {
        let nas = try address("https://nas.local")
        func offered(_ result: HealthCheckResult) -> Bool {
            SetupMessages.offersChangeAddress(for: .check(nas, result))
        }
        #expect(offered(.notLoveseatServer))
        #expect(offered(.incompatible(health("0.2.0"))))
        #expect(offered(.unreachable(.certificateRejected)))
        #expect(offered(.unreachable(.insecureConnectionBlocked)))
        #expect(SetupMessages.offersChangeAddress(for: .address(.invalid)))
        #expect(offered(.unreachable(.timedOut)))
        #expect(offered(.unreachable(.cannotConnect)))
        #expect(offered(.unreachable(.hostNotFound)))
        #expect(!offered(.unavailable(health("0.1.0", status: "unavailable"))))
    }

    @Test func onlyABlockedHTTPAddressPrefersChangeAddress() throws {
        let nas = try address("http://nas.local")
        #expect(
            SetupMessages.prefersChangeAddress(for: .check(nas, .unreachable(.insecureConnectionBlocked))))
        #expect(!SetupMessages.prefersChangeAddress(for: .check(nas, .unreachable(.hostNotFound))))
        #expect(!SetupMessages.prefersChangeAddress(for: .check(nas, .unreachable(.certificateRejected))))
        #expect(!SetupMessages.prefersChangeAddress(for: .check(nas, .unreachable(.timedOut))))
        #expect(!SetupMessages.prefersChangeAddress(for: .address(.invalid)))
    }

    @Test func revokedNoticeText() {
        #expect(text(SetupMessages.text(for: .revoked)) == "This Apple TV is no longer paired.")
    }

    @Test func prefillIsTheAddressOrEmpty() throws {
        let known = try #require(ServerAddress(stored: "https://nas.local:8080/"))
        #expect(SetupMessages.prefill(for: known) == "https://nas.local:8080/")
        #expect(SetupMessages.prefill(for: nil) == "")
    }
}
