import Foundation
import Testing

@testable import LoveseatAPI

struct HealthTests {
    @Test func decodesHealthyServer() throws {
        let health = try JSONDecoder().decode(Health.self, from: fixture("health-ok"))
        #expect(health == Health(status: "ok", name: "loveseattv-server", version: "0.1.0"))
    }

    @Test func decodesUnavailableServer() throws {
        let health = try JSONDecoder().decode(Health.self, from: fixture("health-unavailable"))
        #expect(health == Health(status: "unavailable", name: "loveseattv-server", version: "0.1.0"))
    }
}
