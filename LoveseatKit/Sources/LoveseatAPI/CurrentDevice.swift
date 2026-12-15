public import Foundation

/// The device a token belongs to, as `GET /v1/devices/current` returns it.
public struct CurrentDevice: Decodable, Sendable, Equatable {
    public let deviceId: UUID
    public let name: String
    public let pairedAt: Date

    /// Decodes the server's body. `pairedAt` is ISO 8601 with fractional seconds, and nothing else.
    public static func decode(_ data: Data) throws -> CurrentDevice {
        let decoder = JSONDecoder()
        let style = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
        decoder.dateDecodingStrategy = .custom { decoder in
            let text = try decoder.singleValueContainer().decode(String.self)
            let date = try style.parse(text)
            // The parser accepts a missing fraction; the contract has exactly milliseconds.
            guard style.format(date) == text else {
                throw DecodingError.dataCorrupted(
                    .init(codingPath: decoder.codingPath, debugDescription: "pairedAt needs milliseconds"))
            }
            return date
        }
        return try decoder.decode(CurrentDevice.self, from: data)
    }
}
