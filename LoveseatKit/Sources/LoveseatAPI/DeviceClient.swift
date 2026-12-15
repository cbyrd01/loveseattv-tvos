public import Foundation

/// What the server says about this Apple TV's token.
public enum DeviceCheck: Sendable, Equatable {
    case paired(CurrentDevice)
    /// The server rejected the token with its own `#unauthorized` problem.
    case revoked
    case unreachable(Unreachable)
    /// Any other answer, including a 401 that isn't the server's.
    case unexpected
}

/// Checks and forgets this Apple TV on the server, with its bearer token.
public struct DeviceClient: Sendable {
    /// The largest device response decoded, in bytes.
    static let maxBodyBytes = JSONExchange.maxBodyBytes

    private let transport: any HTTPTransport

    public init(transport: any HTTPTransport) {
        self.transport = transport
    }

    /// Throws `CancellationError` when the task or the request was cancelled.
    public func current(base: URL, token: String) async throws(CancellationError) -> DeviceCheck {
        switch try await transport.exchange(Self.url(base), method: "GET", token: token) {
        case .success(let (data, response)): classify(data: data, response: response)
        case .failure(let unreachable): .unreachable(unreachable)
        }
    }

    /// Asks the server to delete this device. Ignores every outcome: the caller deletes its own
    /// copy of the token regardless.
    public func forget(base: URL, token: String) async {
        _ = try? await transport.exchange(Self.url(base), method: "DELETE", token: token)
    }

    private static func url(_ base: URL) -> URL {
        base.appending(path: "api/v1/devices/current")
    }

    private func classify(data: Data, response: HTTPURLResponse) -> DeviceCheck {
        guard data.count <= Self.maxBodyBytes else { return .unexpected }
        switch response.statusCode {
        case 200:
            return (try? CurrentDevice.decode(data)).map(DeviceCheck.paired) ?? .unexpected
        case 401:
            return isUnauthorizedProblem(data: data, response: response) ? .revoked : .unexpected
        case 502, 503, 504:
            // The device endpoint has no health JSON, so any 503 is a proxy or gateway answering.
            return .unreachable(.gatewayError)
        default:
            return .unexpected
        }
    }

    private func isUnauthorizedProblem(data: Data, response: HTTPURLResponse) -> Bool {
        let header = response.value(forHTTPHeaderField: "Content-Type") ?? ""
        let mediaType = header.split(separator: ";", maxSplits: 1).first?
            .trimmingCharacters(in: .whitespaces).lowercased()
        guard mediaType == Problem.mediaType,
            let problem = try? JSONDecoder().decode(Problem.self, from: data)
        else { return false }
        return problem.name == "unauthorized"
    }
}
