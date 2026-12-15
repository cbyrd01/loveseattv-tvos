import Foundation
import Synchronization

@testable import LoveseatAPI

/// Returns a canned response or throws a canned error, and records each request.
final class FakeTransport: HTTPTransport {
    enum Outcome: Sendable {
        case response(status: Int, body: Data, headers: [String: String])
        case failure(any Error)
    }

    private let outcome: Outcome
    private let recorded = Mutex<[(request: URLRequest, maxBytes: Int)]>([])

    init(_ outcome: Outcome) {
        self.outcome = outcome
    }

    convenience init(status: Int, body: Data, headers: [String: String] = [:]) {
        self.init(.response(status: status, body: body, headers: headers))
    }

    convenience init(status: Int, body: String, headers: [String: String] = [:]) {
        self.init(.response(status: status, body: Data(body.utf8), headers: headers))
    }

    var requests: [URLRequest] { recorded.withLock { $0.map(\.request) } }
    var byteLimits: [Int] { recorded.withLock { $0.map(\.maxBytes) } }

    /// Ignores `maxBytes` beyond recording it: the checker enforces its own cap.
    func send(_ request: URLRequest, maxBytes: Int) async throws -> (Data, HTTPURLResponse) {
        recorded.withLock { $0.append((request, maxBytes)) }
        switch outcome {
        case .failure(let error):
            throw error
        case .response(let status, let body, let headers):
            guard
                let url = request.url,
                let response = HTTPURLResponse(
                    url: url, statusCode: status, httpVersion: nil, headerFields: headers)
            else { throw URLError(.badServerResponse) }
            return (body, response)
        }
    }
}
