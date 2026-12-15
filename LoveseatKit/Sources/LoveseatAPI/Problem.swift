/// An RFC 9457 problem the server returns for a failed request.
public struct Problem: Decodable, Sendable, Equatable {
    public static let mediaType = "application/problem+json"

    public let type: String
    public let title: String
    public let status: Int

    /// The fragment after `#` in `type`, or `nil` when there is none (`about:blank`).
    public var name: String? {
        guard let hash = type.firstIndex(of: "#") else { return nil }
        let fragment = type[type.index(after: hash)...]
        return fragment.isEmpty ? nil : String(fragment)
    }
}
