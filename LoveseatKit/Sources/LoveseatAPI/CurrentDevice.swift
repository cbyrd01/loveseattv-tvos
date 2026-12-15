public import Foundation

/// The device a token belongs to, as `GET /v1/devices/current` returns it.
public struct CurrentDevice: Decodable, Sendable, Equatable {
    public let deviceId: UUID
    public let name: String
    public let pairedAt: Date

    private static let dateStyle = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
    /// The parser accepts a missing fraction; the contract has exactly milliseconds.
    // Regex is immutable but not Sendable.
    private nonisolated(unsafe) static let dateShape = /\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z/

    /// Decodes the server's body. `pairedAt` is ISO 8601 with fractional seconds, and nothing else.
    public static func decode(_ data: Data) throws -> CurrentDevice {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let text = try decoder.singleValueContainer().decode(String.self)
            guard text.wholeMatch(of: dateShape) != nil else {
                throw DecodingError.dataCorrupted(
                    .init(codingPath: decoder.codingPath, debugDescription: "pairedAt needs milliseconds"))
            }
            return try dateStyle.parse(text)
        }
        return try decoder.decode(CurrentDevice.self, from: data)
    }
}
