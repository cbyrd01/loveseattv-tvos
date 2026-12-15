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
    static let maxBodyBytes = 65_536

    private let transport: any HTTPTransport

    public init(transport: any HTTPTransport) {
        self.transport = transport
    }

    /// Throws `CancellationError` when the task or the request was cancelled.
    public func current(base: URL, token: String) async throws(CancellationError) -> DeviceCheck {
        do {
            let (data, response) = try await transport.send(
                request(base: base, token: token, method: "GET"), maxBytes: Self.maxBodyBytes)
            return classify(data: data, response: response)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch {
            return .unreachable(Unreachable(error))
        }
    }

    /// Asks the server to delete this device. Ignores every outcome: the caller deletes its own
    /// copy of the token regardless.
    public func forget(base: URL, token: String) async {
        _ = try? await transport.send(
            request(base: base, token: token, method: "DELETE"), maxBytes: Self.maxBodyBytes)
    }

    private func request(base: URL, token: String, method: String) -> URLRequest {
        var request = URLRequest(
            url: base.appending(path: "api/v1/devices/current"),
            timeoutInterval: URLSessionTransport.deadline)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return request
    }

    private func classify(data: Data, response: HTTPURLResponse) -> DeviceCheck {
        guard data.count <= Self.maxBodyBytes else { return .unexpected }
        switch response.statusCode {
        case 200:
            return (try? CurrentDevice.decode(data)).map(DeviceCheck.paired) ?? .unexpected
        case 401:
            return isUnauthorizedProblem(data: data, response: response) ? .revoked : .unexpected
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
        return problem.type.hasSuffix("#unauthorized")
    }
}
