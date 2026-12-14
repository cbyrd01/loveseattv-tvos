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

    @Test(
        "An explicit scheme gives one candidate, lowercased, encrypted only for https",
        arguments: [
            ("http://192.168.1.20:8080", "http://192.168.1.20:8080/", false),
            ("http://[fd00::1]:8080/", "http://[fd00::1]:8080/", false),
            ("https://host.example/loveseat", "https://host.example/loveseat/", true),
            ("HTTPS://Loveseat.example", "https://loveseat.example/", true),
        ])
    func explicitScheme(input: String, expected: String, encrypted: Bool) throws {
        let candidates = try AddressParser.candidates(from: input)
        #expect(candidates.map(\.url.absoluteString) == [expected])
        #expect(candidates.first?.isEncrypted == encrypted)
    }

    @Test(
        "A host that merely begins with http still parses, with both candidates",
        arguments: ["httpbin.local", "https-nas:8080", "httpd.example/x"])
    func httpLookalikeHosts(input: String) throws {
        #expect(try AddressParser.candidates(from: input).count == 2)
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
            ("http//Voyager.local:18080/ok", .malformedScheme),
            ("https//x", .malformedScheme),
            ("HTTP//x", .malformedScheme),
            ("http:/x", .malformedScheme),
            ("http:x", .malformedScheme),
            ("https:x", .malformedScheme),
        ])
    func rejects(input: String, error: AddressError) {
        #expect(throws: error) { try AddressParser.candidates(from: input) }
    }
}
