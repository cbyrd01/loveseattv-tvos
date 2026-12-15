public import Foundation

/// A server address the app can try. Its URL always ends with `/`, so
/// `url.appending(path: "health")` is the health URL. Never print or log it.
public struct ServerAddress: Sendable, Equatable {
    public let url: URL
    public var isEncrypted: Bool { url.scheme == "https" }
    /// Whether the host is a Tailscale name (`.ts.net`), which App Transport Security blocks over
    /// plain HTTP.
    var isTailscale: Bool { url.host()?.lowercased().hasSuffix(".ts.net") ?? false }

}

extension ServerAddress {
    /// Reads back an address written with `url.absoluteString`. Accepts only what `AddressParser`
    /// produces: an absolute `http` or `https` URL with a host, no user info, query or fragment,
    /// a lowercase authority and a path ending in `/`.
    public init?(stored: String) {
        guard
            let components = URLComponents(string: stored),
            let scheme = components.scheme, scheme == "http" || scheme == "https",
            let host = components.host, !host.isEmpty,
            components.user == nil, components.password == nil,
            components.query == nil, components.fragment == nil,
            components.path.hasSuffix("/"),
            let url = components.url,
            url.absoluteString == stored
        else { return nil }
        self.init(url: url)
    }
}

public enum AddressError: Error, Sendable, Equatable {
    case empty, unsupportedScheme, credentialsNotAllowed, invalid
    /// `http` or `https` followed by `:` or `/` without `://`, such as `http//host`.
    case malformedScheme
}

public enum AddressParser {
    /// The schemes the app accepts, in the order it tries them when none was typed.
    private static let schemes = ["https", "http"]

    /// The URLs to try for what the person typed: the given scheme alone, or HTTPS then HTTP
    /// when none was typed. "Has a scheme" means `://` is present, because `URLComponents`
    /// reads `nas.local:8080` as scheme `nas.local`.
    public static func candidates(from input: String) throws(AddressError) -> [ServerAddress] {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw .empty }

        let tried: [String]
        let rest: String
        if let range = text.range(of: "://") {
            let scheme = text[..<range.lowerBound].lowercased()
            guard schemes.contains(scheme) else { throw .unsupportedScheme }
            tried = [scheme]
            rest = String(text[range.upperBound...])
        } else {
            guard !hasMalformedScheme(text) else { throw .malformedScheme }
            tried = schemes
            rest = text
        }
        var result: [ServerAddress] = []
        for scheme in tried {
            result.append(try address(scheme: scheme, rest: rest))
        }
        return result
    }

    /// Whether the text starts with `http` or `https` and then `:` or `/`, a scheme with its
    /// `://` mistyped. A host like `httpbin.local` or `https-nas:8080` doesn't match.
    private static func hasMalformedScheme(_ text: String) -> Bool {
        let lower = text.lowercased()
        return schemes.contains { lower.hasPrefix($0 + ":") || lower.hasPrefix($0 + "/") }
    }

    private static func address(scheme: String, rest: String) throws(AddressError) -> ServerAddress {
        guard !rest.contains(where: { $0 == "?" || $0 == "#" || $0.isWhitespace }) else {
            throw .invalid
        }
        let slash = rest.firstIndex(of: "/") ?? rest.endIndex
        let authority = rest[..<slash]
        let path = rest[slash...]
        guard !authority.contains("@") else { throw .credentialsNotAllowed }

        let normalizedPath = path.hasSuffix("/") ? String(path) : path + "/"
        guard
            let components = URLComponents(
                string: "\(scheme)://\(authority.lowercased())\(normalizedPath)"),
            let host = components.host, !host.isEmpty,
            components.port.map({ (1...65535).contains($0) }) ?? true,
            let url = components.url
        else { throw .invalid }
        return ServerAddress(url: url)
    }
}
