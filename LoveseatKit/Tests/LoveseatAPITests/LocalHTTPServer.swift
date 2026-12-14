import Foundation
import Network
import Synchronization

private final class PathLog: Sendable {
    let paths = Mutex<[String]>([])
}

/// A throwaway HTTP/1.1 server on 127.0.0.1 with an OS-chosen port. It answers each request
/// with `respond(path)`, closes the connection and records the paths it saw.
final class LocalHTTPServer: Sendable {
    private let listener: NWListener
    private let seen = PathLog()
    let port: UInt16

    /// `respond` maps a request path to the raw bytes of a full HTTP response.
    init(respond: @escaping @Sendable (_ path: String) -> Data) async throws {
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: .any)
        let listener = try NWListener(using: parameters)
        let seen = self.seen
        listener.newConnectionHandler = { connection in
            Self.serve(connection, seen: seen, respond: respond)
        }
        port = try await Self.start(listener)
        self.listener = listener
    }

    var requestedPaths: [String] { seen.paths.withLock { $0 } }

    func stop() { listener.cancel() }

    static func response(status: String, headers: [String] = [], body: Data = Data()) -> Data {
        let head =
            (["HTTP/1.1 \(status)"] + headers + ["Content-Length: \(body.count)", "Connection: close"])
            .joined(separator: "\r\n")
        return Data((head + "\r\n\r\n").utf8) + body
    }

    private static func start(_ listener: NWListener) async throws -> UInt16 {
        try await withCheckedThrowingContinuation { continuation in
            let resumed = Mutex(false)
            listener.stateUpdateHandler = { state in
                let result: Result<UInt16, any Error>
                switch state {
                case .ready:
                    guard let port = listener.port?.rawValue else { return }
                    result = .success(port)
                case .failed(let error):
                    result = .failure(error)
                default:
                    return
                }
                // The listener's queue is concurrent, so resume through the lock exactly once.
                let first = resumed.withLock { done in
                    defer { done = true }
                    return !done
                }
                if first { continuation.resume(with: result) }
            }
            listener.start(queue: .global())
        }
    }

    private static func serve(
        _ connection: NWConnection, seen: PathLog,
        respond: @escaping @Sendable (String) -> Data
    ) {
        connection.start(queue: .global())
        connection.receive(minimumIncompleteLength: 1, maximumLength: 8192) { data, _, _, _ in
            let text = data.flatMap { String(bytes: $0, encoding: .utf8) } ?? ""
            let path = text.split(separator: " ").dropFirst().first.map(String.init) ?? ""
            seen.paths.withLock { $0.append(path) }
            connection.send(
                content: respond(path),
                completion: .contentProcessed { _ in connection.cancel() })
        }
    }
}
