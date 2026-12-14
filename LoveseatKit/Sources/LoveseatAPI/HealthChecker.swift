public import Foundation

/// Why a server couldn't be reached, in terms the setup screen can act on.
public enum Unreachable: Sendable, Equatable {
    case timedOut
    case cannotConnect
    /// DNS found no host by that name, so plain HTTP would fail the same way.
    case hostNotFound
    case secureConnectionFailed
    /// An HTTPS server answered with a certificate that isn't trusted.
    case certificateRejected
    case insecureConnectionBlocked
    /// The address answered, but the server behind it didn't (a proxy's 502, 503 or 504).
    case gatewayError
    case other
}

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
    static let maxBodyBytes = 65_536

    private let transport: any HTTPTransport
    private let requirement: ServerRequirement

    public init(transport: any HTTPTransport, requirement: ServerRequirement = .current) {
        self.transport = transport
        self.requirement = requirement
    }

    /// Throws `CancellationError` when the task or the request was cancelled; the result never
    /// reports that as unreachable.
    public func check(_ base: URL) async throws(CancellationError) -> HealthCheckResult {
        var request = URLRequest(
            url: base.appending(path: "health"), timeoutInterval: URLSessionTransport.deadline)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        do {
            let (data, response) = try await transport.send(request, maxBytes: Self.maxBodyBytes)
            return classify(data: data, status: response.statusCode)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch {
            return .unreachable(Self.unreachable(for: error))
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

    private static func unreachable(for error: any Error) -> Unreachable {
        guard let error = error as? URLError else { return .other }
        switch error.code {
        case .timedOut: return .timedOut
        case .cannotFindHost, .dnsLookupFailed: return .hostNotFound
        case .cannotConnectToHost, .notConnectedToInternet: return .cannotConnect
        case .secureConnectionFailed: return .secureConnectionFailed
        case .serverCertificateUntrusted, .serverCertificateHasBadDate,
            .serverCertificateHasUnknownRoot, .serverCertificateNotYetValid:
            return .certificateRejected
        case .appTransportSecurityRequiresSecureConnection: return .insecureConnectionBlocked
        default: return .other
        }
    }
}
