import Foundation
import Testing

@testable import LoveseatSetup

struct ServerCredentialsTests {
    private func address(_ text: String) throws -> ServerAddress {
        try #require(ServerAddress(stored: text))
    }

    @Test(
        "A stored address round-trips to what the parser produced",
        arguments: ["https://nas.local:8080/", "http://192.168.1.212:18080/"])
    func storedAddressRoundTrips(text: String) throws {
        let parsed = try #require(AddressParser.candidates(from: text).first)
        #expect(ServerAddress(stored: parsed.url.absoluteString) == parsed)
    }

    @Test(
        "A stored address that isn't an absolute http(s) URL ending in a slash is rejected",
        arguments: ["ftp://x/", "https://x", "https://u@x/", "https://x/?q", "https://x/#f", ""])
    func storedAddressRejects(text: String) {
        #expect(ServerAddress(stored: text) == nil)
    }

    @Test("The description hides the token and the address")
    func descriptionHidesToken() throws {
        let credentials = ServerCredentials(
            address: try address("https://nas.local/"), token: "secret-token")
        #expect(credentials.description == "ServerCredentials(redacted)")
        #expect(!"\(credentials)".contains("secret-token"))
    }

    @Test("The debug description, a mirror and dump all hide the token")
    func debugDescriptionHidesToken() throws {
        let credentials = ServerCredentials(
            address: try address("https://nas.local/"), token: "secret-token")
        #expect(credentials.debugDescription == "ServerCredentials(redacted)")
        var dumped = ""
        // swiftlint:disable:next no_print // dump writes to a string here, not stdout
        dump(credentials, to: &dumped)
        #expect(!dumped.contains("secret-token"))
        #expect(!dumped.contains("nas.local"))
    }

    @Test("The mirror has no children")
    func mirrorHasNoChildren() throws {
        let credentials = ServerCredentials(
            address: try address("https://nas.local/"), token: "secret-token")
        #expect(Mirror(reflecting: credentials).children.isEmpty)
    }

    @Test("A readable item gives its credentials")
    func readableItem() throws {
        let credentials = KeychainCredentialStore.credentials(
            account: "https://nas.local/", data: Data("tok".utf8))
        #expect(credentials == ServerCredentials(address: try address("https://nas.local/"), token: "tok"))
    }

    @Test("An unreadable item gives nil")
    func unreadableItemIsDiscarded() {
        #expect(KeychainCredentialStore.credentials(account: "nope", data: Data("tok".utf8)) == nil)
        #expect(
            KeychainCredentialStore.credentials(account: "https://nas.local/", data: Data([0xFF, 0xFE]))
                == nil)
        #expect(KeychainCredentialStore.credentials(account: "https://nas.local/", data: Data()) == nil)
    }
}
