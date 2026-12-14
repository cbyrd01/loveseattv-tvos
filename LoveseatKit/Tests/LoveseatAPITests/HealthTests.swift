import Foundation
import Testing

@testable import LoveseatAPI

struct HealthTests {
    private func decode(_ fixture: String) throws -> Health {
        let url = try #require(
            Bundle.module.url(forResource: fixture, withExtension: "json", subdirectory: "Fixtures"))
        return try JSONDecoder().decode(Health.self, from: Data(contentsOf: url))
    }

    @Test func decodesHealthyServer() throws {
        let health = try decode("health-ok")
        #expect(health == Health(status: "ok", name: "loveseattv-server", version: "0.1.0"))
    }

    @Test func decodesUnavailableServer() throws {
        let health = try decode("health-unavailable")
        #expect(health == Health(status: "unavailable", name: "loveseattv-server", version: "0.1.0"))
    }
}
