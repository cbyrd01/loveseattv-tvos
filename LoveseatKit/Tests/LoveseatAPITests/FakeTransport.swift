import Foundation
import Synchronization

@testable import LoveseatAPI

/// Returns a canned response or throws a canned error, and records each request.
final class FakeTransport: HTTPTransport {
    enum Outcome: Sendable {
        case response(status: Int, body: Data)
        case failure(any Error)
    }

    private let outcome: Outcome
    private let recorded = Mutex<[URLRequest]>([])

    init(_ outcome: Outcome) {
        self.outcome = outcome
    }

    convenience init(status: Int, body: Data) {
        self.init(.response(status: status, body: body))
    }

    convenience init(status: Int, body: String) {
        self.init(.response(status: status, body: Data(body.utf8)))
    }

    var requests: [URLRequest] { recorded.withLock { $0 } }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        recorded.withLock { $0.append(request) }
        switch outcome {
        case .failure(let error):
            throw error
        case .response(let status, let body):
            guard
                let url = request.url,
                let response = HTTPURLResponse(
                    url: url, statusCode: status, httpVersion: nil, headerFields: nil)
            else { throw URLError(.badServerResponse) }
            return (body, response)
        }
    }
}
