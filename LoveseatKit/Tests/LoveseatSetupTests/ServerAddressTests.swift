import Foundation
import Testing

@testable import LoveseatSetup

struct ServerAddressTests {
    private func urls(_ input: String) throws(AddressError) -> [String] {
        try AddressParser.candidates(from: input).map(\.url.absoluteString)
    }

    @Test(
        "A bare host gets HTTPS, then HTTP",
        arguments: [
            (
                "loveseat.unicorn-grue.ts.net",
                ["https://loveseat.unicorn-grue.ts.net/", "http://loveseat.unicorn-grue.ts.net/"]
            ),
            ("  nas.local:8080  ", ["https://nas.local:8080/", "http://nas.local:8080/"]),
        ])
    func bareHost(input: String, expected: [String]) throws {
        #expect(try urls(input) == expected)
    }

    @Test("An explicit scheme gives one candidate")
    func explicitScheme() throws {
        #expect(try urls("http://192.168.1.20:8080") == ["http://192.168.1.20:8080/"])
        #expect(try urls("http://[fd00::1]:8080/") == ["http://[fd00::1]:8080/"])
        #expect(try urls("https://host.example/loveseat") == ["https://host.example/loveseat/"])
    }

    @Test("Scheme and host are lowercased")
    func lowercases() throws {
        let candidates = try AddressParser.candidates(from: "HTTPS://Loveseat.example")
        #expect(candidates.map(\.url.absoluteString) == ["https://loveseat.example/"])
        #expect(candidates.first?.isEncrypted == true)
    }

    @Test("Plain HTTP is not encrypted")
    func httpNotEncrypted() throws {
        #expect(try AddressParser.candidates(from: "http://192.168.1.20:8080").first?.isEncrypted == false)
    }

    @Test(
        "Bad input throws the matching error",
        arguments: [
            ("", AddressError.empty),
            ("   ", .empty),
            ("ftp://host", .unsupportedScheme),
            ("http://user:pw@host", .credentialsNotAllowed),
            ("host:99999", .invalid),
            ("http://", .invalid),
            ("host?x=1", .invalid),
            ("host#a", .invalid),
            ("ho st", .invalid),
        ])
    func rejects(input: String, error: AddressError) {
        #expect(throws: error) { try AddressParser.candidates(from: input) }
    }
}
