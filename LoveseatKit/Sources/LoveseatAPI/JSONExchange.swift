import Foundation

enum JSONExchange {
    /// The largest JSON body either client decodes, in bytes.
    static let maxBodyBytes = 65_536
}

extension HTTPTransport {
    /// Sends a JSON request, with `token` as a bearer when given, and sorts the failures:
    /// throws `CancellationError` when the task or the request was cancelled, and returns
    /// `.failure` with what the setup screen can act on for any other error.
    func exchange(
        _ url: URL, method: String, token: String? = nil
    ) async throws(CancellationError) -> Result<(Data, HTTPURLResponse), Unreachable> {
        var request = URLRequest(url: url, timeoutInterval: URLSessionTransport.deadline)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        do {
            return .success(try await send(request, maxBytes: JSONExchange.maxBodyBytes))
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch {
            return .failure(Unreachable(error))
        }
    }
}
