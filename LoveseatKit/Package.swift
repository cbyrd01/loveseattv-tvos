// swift-tools-version: 6.4
import PackageDescription

// Applied to every target, test targets included. No default isolation: the package's logic
// is plain Sendable code that callers isolate as they need.
let strictSettings: [SwiftSetting] = [
    .treatAllWarnings(as: .error),
    .enableUpcomingFeature("ExistentialAny"),
    .enableUpcomingFeature("MemberImportVisibility"),
    .enableUpcomingFeature("InternalImportsByDefault"),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
]

let package = Package(
    name: "LoveseatKit",
    platforms: [.tvOS(.v27)],
    products: [
        .library(name: "LoveseatKit", targets: ["LoveseatAPI", "LoveseatSetup"])
    ],
    targets: [
        .target(name: "LoveseatAPI", swiftSettings: strictSettings),
        .target(
            name: "LoveseatSetup",
            dependencies: ["LoveseatAPI"],
            resources: [.process("Localizable.xcstrings")],
            swiftSettings: strictSettings
        ),
        .testTarget(
            name: "LoveseatSetupTests",
            dependencies: ["LoveseatSetup"],
            swiftSettings: strictSettings
        ),
        .testTarget(
            name: "LoveseatAPITests",
            dependencies: ["LoveseatAPI"],
            resources: [.copy("Fixtures")],
            swiftSettings: strictSettings
        ),
    ]
)
