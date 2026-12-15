/// The paired server's address and the bearer token it issued. Never print or log it.
public struct ServerCredentials: Sendable, Equatable, CustomStringConvertible,
    CustomDebugStringConvertible, CustomReflectable
{
    public let address: ServerAddress
    public let token: String

    public init(address: ServerAddress, token: String) {
        self.address = address
        self.token = token
    }

    public var description: String { "ServerCredentials(redacted)" }
    public var debugDescription: String { description }
    /// No children, so `dump` and `Mirror` can't print the token or the address.
    public var customMirror: Mirror { Mirror(self, children: [:]) }
}

/// Where the paired credentials are kept.
public protocol CredentialStore: Sendable {
    func load() throws -> ServerCredentials?
    func save(_ credentials: ServerCredentials) throws
    func delete() throws
}
