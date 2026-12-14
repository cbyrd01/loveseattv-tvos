/// The body of the server's `GET /health`: 200 with `status` "ok", or 503 with "unavailable".
public struct Health: Sendable, Equatable, Decodable {
    public let status: String
    public let name: String
    public let version: String

    public init(status: String, name: String, version: String) {
        self.status = status
        self.name = name
        self.version = version
    }
}
