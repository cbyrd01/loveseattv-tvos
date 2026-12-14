import Foundation
import Testing

@testable import LoveseatAPI

struct HealthCheckerTests {
    private static let base: URL = {
        var parts = URLComponents()
        parts.scheme = "https"
        parts.host = "nas.local"
        parts.port = 8080
        parts.path = "/"
        return parts.url ?? URL(filePath: "/")
    }()

    private let ok = Health(status: "ok", name: "loveseattv-server", version: "0.1.0")
    private let unavailable = Health(status: "unavailable", name: "loveseattv-server", version: "0.1.0")

    private func fixture(_ name: String) throws -> Data {
        let url = try #require(
            Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures"))
        return try Data(contentsOf: url)
    }

    private func check(_ transport: FakeTransport) async -> HealthCheckResult {
        await HealthChecker(transport: transport).check(Self.base)
    }

    @Test func healthyServerIsReadyAndRequestIsPlain() async throws {
        let transport = FakeTransport(status: 200, body: try fixture("health-ok"))
        #expect(await check(transport) == .ready(ok))
        let request = try #require(transport.requests.first)
        #expect(transport.requests.count == 1)
        #expect(request.url?.absoluteString == "https://nas.local:8080/health")
        #expect(request.httpMethod == "GET")
        #expect(request.value(forHTTPHeaderField: "Accept") == "application/json")
        #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
        #expect(request.timeoutInterval == 10)
    }

    @Test func unavailableServer() async throws {
        let transport = FakeTransport(status: 503, body: try fixture("health-unavailable"))
        #expect(await check(transport) == .unavailable(unavailable))
    }

    @Test func degradedStatusIsUnavailable() async {
        let body = #"{"status":"degraded","name":"loveseattv-server","version":"0.1.0"}"#
        let result = await check(FakeTransport(status: 200, body: body))
        let expected = Health(status: "degraded", name: "loveseattv-server", version: "0.1.0")
        #expect(result == .unavailable(expected))
    }

    @Test(arguments: ["0.2.0", "banana", "1.0.0"])
    func unsupportedVersionIsIncompatible(version: String) async {
        let body = #"{"status":"ok","name":"loveseattv-server","version":"\#(version)"}"#
        let result = await check(FakeTransport(status: 200, body: body))
        #expect(result == .incompatible(Health(status: "ok", name: "loveseattv-server", version: version)))
    }

    @Test func htmlIsNotLoveseat() async {
        let result = await check(FakeTransport(status: 200, body: "<html><body>Router</body></html>"))
        #expect(result == .notLoveseatServer)
    }

    @Test func otherNameIsNotLoveseat() async {
        let body = #"{"status":"ok","name":"other","version":"0.1.0"}"#
        #expect(await check(FakeTransport(status: 200, body: body)) == .notLoveseatServer)
    }

    @Test(arguments: [404, 500])
    func unexpectedStatusIsNotLoveseat(status: Int) async throws {
        let transport = FakeTransport(status: status, body: try fixture("health-ok"))
        #expect(await check(transport) == .notLoveseatServer)
    }

    private func padded(toBytes count: Int) -> String {
        let json = #"{"status":"ok","name":"loveseattv-server","version":"0.1.0"}"#
        return json + String(repeating: " ", count: count - json.utf8.count)
    }

    @Test func bodyAtTheCapIsAccepted() async {
        let body = padded(toBytes: 65_536)
        #expect(await check(FakeTransport(status: 200, body: body)) == .ready(ok))
    }

    @Test func bodyOneByteOverTheCapIsRejected() async {
        let body = padded(toBytes: 65_537)
        #expect(await check(FakeTransport(status: 200, body: body)) == .notLoveseatServer)
    }

    @Test func requestKeepsTheBasePath() async throws {
        let transport = FakeTransport(status: 200, body: try fixture("health-ok"))
        let base = try #require(URL(string: "https://host.example/prefix/"))
        _ = await HealthChecker(transport: transport).check(base)
        #expect(transport.requests.first?.url?.absoluteString == "https://host.example/prefix/health")
    }

    @Test(arguments: [
        (URLError.Code.timedOut, Unreachable.timedOut),
        (.cannotFindHost, .cannotConnect),
        (.cannotConnectToHost, .cannotConnect),
        (.notConnectedToInternet, .cannotConnect),
        (.serverCertificateUntrusted, .secureConnectionFailed),
        (.secureConnectionFailed, .secureConnectionFailed),
        (.appTransportSecurityRequiresSecureConnection, .insecureConnectionBlocked),
        (.cancelled, .other),
    ])
    func thrownErrorsAreMapped(code: URLError.Code, expected: Unreachable) async {
        let transport = FakeTransport(.failure(URLError(code)))
        #expect(await check(transport) == .unreachable(expected))
    }

    @Test func nonURLErrorIsOther() async {
        struct Boom: Error {}
        #expect(await check(FakeTransport(.failure(Boom()))) == .unreachable(.other))
    }
}
