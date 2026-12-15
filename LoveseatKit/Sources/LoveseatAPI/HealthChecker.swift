public import Foundation

public enum HealthCheckResult: Sendable, Equatable {
    case ready(Health)
    case unavailable(Health)
    case incompatible(Health)
    /// Something answered, but it isn't a LoveseatTV server.
    case notLoveseatServer
    case unreachable(Unreachable)
}

/// Asks a server's `GET /health` whether it is a usable LoveseatTV server. Sends no credentials.
public struct HealthChecker: Sendable {
    /// The largest `/health` body decoded, in bytes.
    static let maxBodyBytes = JSONExchange.maxBodyBytes

    private let transport: any HTTPTransport
    private let requirement: ServerRequirement

    public init(transport: any HTTPTransport, requirement: ServerRequirement = .current) {
        self.transport = transport
        self.requirement = requirement
    }

    /// Throws `CancellationError` when the task or the request was cancelled; the result never
    /// reports that as unreachable.
    public func check(_ base: URL) async throws(CancellationError) -> HealthCheckResult {
        switch try await transport.exchange(base.appending(path: "health"), method: "GET") {
        case .success(let (data, response)): classify(data: data, status: response.statusCode)
        case .failure(let unreachable): .unreachable(unreachable)
        }
    }

    private func classify(data: Data, status: Int) -> HealthCheckResult {
        if status == 502 || status == 504 { return .unreachable(.gatewayError) }
        guard data.count <= Self.maxBodyBytes, status == 200 || status == 503,
            let health = try? JSONDecoder().decode(Health.self, from: data),
            health.name == ServerRequirement.serverName
        else {
            // A 503 that isn't LoveseatTV's own health JSON is treated as a gateway error,
            // typically a proxy whose backend is down.
            return status == 503 ? .unreachable(.gatewayError) : .notLoveseatServer
        }
        if status == 503 || health.status != "ok" { return .unavailable(health) }
        guard let version = ServerVersion(health.version), requirement.accepts(version) else {
            return .incompatible(health)
        }
        return .ready(health)
    }
}
