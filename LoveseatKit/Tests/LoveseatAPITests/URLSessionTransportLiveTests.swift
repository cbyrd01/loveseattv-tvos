import Foundation
import Testing

@testable import LoveseatAPI

struct URLSessionTransportLiveTests {
    private func get(_ server: LocalHTTPServer, _ path: String) throws -> URLRequest {
        URLRequest(url: try #require(URL(string: "http://127.0.0.1:\(server.port)\(path)")))
    }

    @Test func capsTheBodyAtOneBytePastMaxBytes() async throws {
        let big = Data(repeating: 0x61, count: 1_048_576)
        let server = try await LocalHTTPServer { _ in LocalHTTPServer.response(status: "200 OK", body: big) }
        defer { server.stop() }

        let (data, response) = try await URLSessionTransport().send(
            try get(server, "/big"), maxBytes: 65_536)

        #expect(response.statusCode == 200)
        #expect(data.count == 65_537)
    }

    @Test func refusesARedirectToAnotherOrigin() async throws {
        let other = try await LocalHTTPServer { _ in LocalHTTPServer.response(status: "200 OK") }
        defer { other.stop() }
        let location = "Location: http://127.0.0.1:\(other.port)/landed"
        let server = try await LocalHTTPServer { _ in
            LocalHTTPServer.response(status: "302 Found", headers: [location])
        }
        defer { server.stop() }

        let (_, response) = try await URLSessionTransport().send(
            try get(server, "/hop-other"), maxBytes: 1_024)

        #expect(response.statusCode == 302)
        #expect(other.requestedPaths.isEmpty)
    }

    @Test func followsARedirectOnTheSameOrigin() async throws {
        let server = try await LocalHTTPServer { path in
            path == "/small"
                ? LocalHTTPServer.response(status: "200 OK", body: Data("small".utf8))
                : LocalHTTPServer.response(status: "302 Found", headers: ["Location: /small"])
        }
        defer { server.stop() }

        let (data, response) = try await URLSessionTransport().send(
            try get(server, "/hop-same"), maxBytes: 1_024)

        #expect(response.statusCode == 200)
        #expect(String(bytes: data, encoding: .utf8) == "small")
        #expect(server.requestedPaths == ["/hop-same", "/small"])
    }
}
