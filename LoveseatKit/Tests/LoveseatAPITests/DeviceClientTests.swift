import Foundation
import Testing

@testable import LoveseatAPI

struct DeviceClientTests {
    private let problemHeaders = ["Content-Type": "application/problem+json"]

    private func base() throws -> URL {
        try #require(URL(string: "https://nas.local:8080/"))
    }

    private func problem(_ name: String) -> String {
        #"{"type":"https://loveseattv.dev/problems#\#(name)","title":"t","status":401}"#
    }

    private func current(_ transport: FakeTransport) async throws -> DeviceCheck {
        try await DeviceClient(transport: transport).current(base: base(), token: "lstv_x")
    }

    @Test func sendsBearerToCurrent() async throws {
        let transport = FakeTransport(status: 200, body: try fixture("device-current"))
        _ = try await current(transport)
        let request = try #require(transport.requests.first)
        #expect(request.url?.absoluteString == "https://nas.local:8080/api/v1/devices/current")
        #expect(request.httpMethod == "GET")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer lstv_x")
        #expect(request.value(forHTTPHeaderField: "Accept") == "application/json")
        #expect(transport.byteLimits == [DeviceClient.maxBodyBytes])
    }

    @Test func okIsPaired() async throws {
        let body = try fixture("device-current")
        let result = try await current(FakeTransport(status: 200, body: body))
        #expect(result == .paired(try CurrentDevice.decode(body)))
    }

    @Test func okWithBadBodyIsUnexpected() async throws {
        #expect(try await current(FakeTransport(status: 200, body: "{}")) == .unexpected)
    }

    @Test func problem401IsRevoked() async throws {
        let transport = FakeTransport(status: 401, body: problem("unauthorized"), headers: problemHeaders)
        #expect(try await current(transport) == .revoked)
    }

    @Test func problemMediaTypeIgnoresParametersAndCase() async throws {
        let headers = ["Content-Type": "Application/Problem+JSON; charset=utf-8"]
        let transport = FakeTransport(status: 401, body: problem("unauthorized"), headers: headers)
        #expect(try await current(transport) == .revoked)
    }

    @Test func proxy401IsNotRevoked() async throws {
        let transport = FakeTransport(
            status: 401, body: "<html>no</html>", headers: ["Content-Type": "text/html"])
        #expect(try await current(transport) == .unexpected)
    }

    @Test func other401ProblemIsNotRevoked() async throws {
        let transport = FakeTransport(status: 401, body: problem("invalid-code"), headers: problemHeaders)
        #expect(try await current(transport) == .unexpected)
    }

    @Test("Gateway statuses are unreachable", arguments: [502, 503, 504])
    func gatewayStatusIsUnreachable(status: Int) async throws {
        let transport = FakeTransport(status: status, body: "<html>down</html>")
        #expect(try await current(transport) == .unreachable(.gatewayError))
    }

    @Test func connectionErrorIsUnreachable() async throws {
        let transport = FakeTransport(.failure(URLError(.cannotConnectToHost)))
        #expect(try await current(transport) == .unreachable(.cannotConnect))
    }

    @Test func oversizedBodyIsUnexpected() async throws {
        let body = Data(repeating: 0x20, count: DeviceClient.maxBodyBytes + 1)
        #expect(try await current(FakeTransport(status: 200, body: body)) == .unexpected)
    }

    @Test func cancellationThrows() async throws {
        let transport = FakeTransport(.failure(CancellationError()))
        await #expect(throws: CancellationError.self) { try await current(transport) }
        let urlCancelled = FakeTransport(.failure(URLError(.cancelled)))
        await #expect(throws: CancellationError.self) { try await current(urlCancelled) }
    }

    @Test func forgetSendsDelete() async throws {
        let transport = FakeTransport(status: 204, body: "")
        await DeviceClient(transport: transport).forget(base: try base(), token: "lstv_x")
        let request = try #require(transport.requests.first)
        #expect(request.url?.absoluteString == "https://nas.local:8080/api/v1/devices/current")
        #expect(request.httpMethod == "DELETE")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer lstv_x")
    }

    @Test func forgetSwallowsFailure() async throws {
        let transport = FakeTransport(.failure(URLError(.timedOut)))
        await DeviceClient(transport: transport).forget(base: try base(), token: "lstv_x")
        #expect(transport.requests.count == 1)
    }
}
