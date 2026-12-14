/// A server's `major.minor.patch` version. Pre-release and build suffixes are ignored.
public struct ServerVersion: Sendable, Comparable, CustomStringConvertible {
    public let major: Int
    public let minor: Int
    public let patch: Int

    public init(_ major: Int, _ minor: Int, _ patch: Int) {
        self.major = major
        self.minor = minor
        self.patch = patch
    }

    /// Parses `1.2.3`, `1.2.3-beta.1` or `1.2.3+build.5`; anything else is `nil`.
    public init?(_ text: String) {
        let core = text.prefix { $0 != "-" && $0 != "+" }
        let parts = core.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3 else { return nil }
        let numbers = parts.compactMap { part in
            part.allSatisfy { $0.isASCII && $0.isNumber } ? Int(part) : nil
        }
        guard numbers.count == 3 else { return nil }
        self.init(numbers[0], numbers[1], numbers[2])
    }

    public var description: String { "\(major).\(minor).\(patch)" }

    public static func < (lhs: ServerVersion, rhs: ServerVersion) -> Bool {
        (lhs.major, lhs.minor, lhs.patch) < (rhs.major, rhs.minor, rhs.patch)
    }
}

/// Which server versions the app works with.
public struct ServerRequirement: Sendable {
    public static let serverName = "loveseattv-server"
    public static let current = ServerRequirement(minimum: ServerVersion(0, 1, 0))

    public let minimum: ServerVersion

    public init(minimum: ServerVersion) {
        self.minimum = minimum
    }

    /// A version at or above the minimum with the same major; while the major is 0, the same
    /// minor too.
    public func accepts(_ version: ServerVersion) -> Bool {
        guard version >= minimum, version.major == minimum.major else { return false }
        return minimum.major != 0 || version.minor == minimum.minor
    }
}
