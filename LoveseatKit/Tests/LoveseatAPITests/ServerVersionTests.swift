import Testing

@testable import LoveseatAPI

struct ServerVersionTests {
    @Test func parsesPlainVersion() {
        #expect(ServerVersion("0.1.0") == ServerVersion(0, 1, 0))
    }

    @Test func ignoresPreReleaseAndBuildSuffixes() {
        #expect(ServerVersion("1.2.3-beta.1") == ServerVersion(1, 2, 3))
        #expect(ServerVersion("1.2.3+build.5") == ServerVersion(1, 2, 3))
    }

    @Test(arguments: ["", "1.2", "v1.2.3", "1.2.x", "-1.0.0"])
    func rejectsMalformedText(_ text: String) {
        #expect(ServerVersion(text) == nil)
    }

    @Test func ordersByMajorMinorPatch() {
        #expect(ServerVersion(0, 1, 0) < ServerVersion(0, 1, 1))
        #expect(ServerVersion(0, 1, 1) < ServerVersion(0, 2, 0))
        #expect(ServerVersion(0, 2, 0) < ServerVersion(1, 0, 0))
    }

    @Test func describesAsDottedText() {
        #expect(ServerVersion(1, 2, 3).description == "1.2.3")
    }

    @Test(arguments: [
        (ServerVersion(0, 1, 0), true), (ServerVersion(0, 1, 7), true),
        (ServerVersion(0, 2, 0), false), (ServerVersion(0, 0, 9), false),
        (ServerVersion(1, 0, 0), false),
    ])
    func zeroMajorRequiresSameMinor(version: ServerVersion, accepted: Bool) {
        #expect(ServerRequirement(minimum: ServerVersion(0, 1, 0)).accepts(version) == accepted)
    }

    @Test(arguments: [
        (ServerVersion(1, 2, 0), true), (ServerVersion(1, 9, 0), true),
        (ServerVersion(1, 1, 9), false), (ServerVersion(2, 0, 0), false),
    ])
    func stableMajorRequiresSameMajor(version: ServerVersion, accepted: Bool) {
        #expect(ServerRequirement(minimum: ServerVersion(1, 2, 0)).accepts(version) == accepted)
    }

    @Test func currentRequirementIsZeroOneZero() {
        #expect(ServerRequirement.current.minimum == ServerVersion(0, 1, 0))
        #expect(ServerRequirement.serverName == "loveseattv-server")
    }
}
