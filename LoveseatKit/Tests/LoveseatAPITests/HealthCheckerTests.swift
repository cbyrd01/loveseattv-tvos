import Foundation
import Testing

@testable import LoveseatAPI

struct HealthCheckerTests {
    private let ok = Health(status: "ok", name: "loveseattv-server", version: "0.1.0")
    private let unavailable = Health(status: "unavailable", name: "loveseattv-server", version: "0.1.0")

    private func base() throws -> URL {
        try #require(URL(string: "https://nas.local:8080/"))
    }

    private func check(_ transport: FakeTransport) async throws -> HealthCheckResult {
        try await HealthChecker(transport: transport).check(base())
    }

    @Test func healthyServerIsReadyAndRequestIsPlain() async throws {
        let transport = FakeTransport(status: 200, body: try fixture("health-ok"))
        #expect(try await check(transport) == .ready(ok))
        let request = try #require(transport.requests.first)
        #expect(transport.requests.count == 1)
        #expect(request.url?.absoluteString == "https://nas.local:8080/health")
        #expect(request.httpMethod == "GET")
        #expect(request.value(forHTTPHeaderField: "Accept") == "application/json")
        #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
        #expect(request.timeoutInterval == URLSessionTransport.deadline)
        #expect(transport.byteLimits == [HealthChecker.maxBodyBytes])
    }

    @Test func unavailableServer() async throws {
        let transport = FakeTransport(status: 503, body: try fixture("health-unavailable"))
        #expect(try await check(transport) == .unavailable(unavailable))
    }

    @Test func degradedStatusIsUnavailable() async throws {
        let body = #"{"status":"degraded","name":"loveseattv-server","version":"0.1.0"}"#
        let result = try await check(FakeTransport(status: 200, body: body))
        let expected = Health(status: "degraded", name: "loveseattv-server", version: "0.1.0")
        #expect(result == .unavailable(expected))
    }

    @Test(arguments: ["0.2.0", "banana", "1.0.0"])
    func unsupportedVersionIsIncompatible(version: String) async throws {
        let body = #"{"status":"ok","name":"loveseattv-server","version":"\#(version)"}"#
        let result = try await check(FakeTransport(status: 200, body: body))
        #expect(result == .incompatible(Health(status: "ok", name: "loveseattv-server", version: version)))
    }

    @Test(
        "A 200 that isn't a LoveseatTV health body",
        arguments: [
            "<html><body>Router</body></html>",
            #"{"status":"ok","name":"other","version":"0.1.0"}"#,
        ])
    func otherBodyIsNotLoveseat(body: String) async throws {
        #expect(try await check(FakeTransport(status: 200, body: body)) == .notLoveseatServer)
    }

    @Test(arguments: [404, 500])
    func unexpectedStatusIsNotLoveseat(status: Int) async throws {
        let transport = FakeTransport(status: status, body: try fixture("health-ok"))
        #expect(try await check(transport) == .notLoveseatServer)
    }

    @Test(
        "A gateway that answers for a server that didn't",
        arguments: [
            (502, "<html><body>Bad Gateway</body></html>"),
            (503, "<html><body>Service Unavailable</body></html>"),
            (504, "<html><body>Gateway Timeout</body></html>"),
        ])
    func gatewayErrors(status: Int, body: String) async throws {
        let result = try await check(FakeTransport(status: status, body: body))
        #expect(result == .unreachable(.gatewayError))
    }

    private func padded(toBytes count: Int) -> String {
        let json = #"{"status":"ok","name":"loveseattv-server","version":"0.1.0"}"#
        return json + String(repeating: " ", count: count - json.utf8.count)
    }

    @Test("A body at the cap is read; one byte over is not", arguments: [(65_536, true), (65_537, false)])
    func bodyCap(bytes: Int, accepted: Bool) async throws {
        let result = try await check(FakeTransport(status: 200, body: padded(toBytes: bytes)))
        #expect(result == (accepted ? .ready(ok) : .notLoveseatServer))
    }

    @Test func requestKeepsTheBasePath() async throws {
        let transport = FakeTransport(status: 200, body: try fixture("health-ok"))
        let base = try #require(URL(string: "https://host.example/prefix/"))
        _ = try await HealthChecker(transport: transport).check(base)
        #expect(transport.requests.first?.url?.absoluteString == "https://host.example/prefix/health")
    }

    @Test(arguments: [
        (URLError.Code.timedOut, Unreachable.timedOut),
        (.cannotFindHost, .hostNotFound),
        (.dnsLookupFailed, .hostNotFound),
        (.cannotConnectToHost, .cannotConnect),
        (.notConnectedToInternet, .cannotConnect),
        (.serverCertificateUntrusted, .certificateRejected),
        (.serverCertificateHasBadDate, .certificateRejected),
        (.serverCertificateHasUnknownRoot, .certificateRejected),
        (.serverCertificateNotYetValid, .certificateRejected),
        (.secureConnectionFailed, .secureConnectionFailed),
        (.appTransportSecurityRequiresSecureConnection, .insecureConnectionBlocked),
    ])
    func thrownErrorsAreMapped(code: URLError.Code, expected: Unreachable) async throws {
        let transport = FakeTransport(.failure(URLError(code)))
        #expect(try await check(transport) == .unreachable(expected))
    }

    @Test func nonURLErrorIsOther() async throws {
        struct Boom: Error {}
        #expect(try await check(FakeTransport(.failure(Boom()))) == .unreachable(.other))
    }

    @Test(
        "Both forms of cancellation are thrown, not reported as unreachable",
        arguments: [CancellationError() as any Error, URLError(.cancelled)])
    func cancellationIsThrown(error: any Error) async throws {
        let transport = FakeTransport(.failure(error))
        await #expect(throws: CancellationError.self) { try await check(transport) }
    }
}
