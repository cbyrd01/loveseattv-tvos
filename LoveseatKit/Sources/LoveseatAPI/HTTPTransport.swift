public import Foundation

/// Sends one request and returns the body with its HTTP response.
public protocol HTTPTransport: Sendable {
    /// Returns at most `maxBytes + 1` bytes of the body, so a caller can tell it was cut off.
    func send(_ request: URLRequest, maxBytes: Int) async throws -> (Data, HTTPURLResponse)
}

/// The production transport, backed by a `URLSession`. By default it owns an ephemeral session
/// with a total deadline of `deadline`, reads at most one byte past the caller's cap and
/// refuses a redirect to another origin. `send` is `@concurrent`, so the read loop runs off the
/// caller's actor.
public struct URLSessionTransport: HTTPTransport {
    /// The longest any request may take, in seconds.
    public static let deadline: TimeInterval = 10

    private let session: URLSession

    public init() {
        session = URLSession(configuration: Self.makeConfiguration())
    }

    static func makeConfiguration() -> URLSessionConfiguration {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = deadline
        configuration.timeoutIntervalForResource = deadline
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        return configuration
    }

    /// A redirect must stay on the same origin: scheme, host (any case) and port, with the
    /// scheme's default port filled in.
    static func allowsRedirect(from: URL, to: URL) -> Bool {
        origin(of: from) == origin(of: to)
    }

    private static func origin(of url: URL) -> [String?] {
        let scheme = url.scheme?.lowercased()
        let defaultPort = scheme == "https" ? 443 : scheme == "http" ? 80 : nil
        return [scheme, url.host()?.lowercased(), (url.port ?? defaultPort).map(String.init)]
    }

    @concurrent
    public func send(_ request: URLRequest, maxBytes: Int) async throws -> (Data, HTTPURLResponse) {
        let (bytes, response) = try await session.bytes(for: request, delegate: RedirectGuard())
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        let limit = maxBytes + 1
        var data = Data()
        if response.expectedContentLength > 0 {
            data.reserveCapacity(Int(min(response.expectedContentLength, Int64(limit))))
        }
        for try await byte in bytes.prefix(limit) {
            data.append(byte)
        }
        return (data, http)
    }
}

private final class RedirectGuard: NSObject, URLSessionTaskDelegate {
    // Use the async delegate method once the Swift compiler no longer crashes on it (crashes in
    // Swift 6.4.2).
    func urlSession(
        _ session: URLSession, task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
        completionHandler: @escaping @Sendable (URLRequest?) -> Void
    ) {
        guard let from = response.url ?? task.originalRequest?.url, let to = request.url,
            URLSessionTransport.allowsRedirect(from: from, to: to)
        else { return completionHandler(nil) }
        completionHandler(request)
    }
}
