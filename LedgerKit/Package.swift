// swift-tools-version: 6.2
import PackageDescription

let strictSettings: [SwiftSetting] = [
    .treatAllWarnings(as: .error),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances")
]

let package = Package(
    name: "LedgerKit",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "LedgerDomain", targets: ["LedgerDomain"]),
        .library(name: "LedgerData", targets: ["LedgerData"])
    ],
    targets: [
        .target(name: "LedgerDomain", swiftSettings: strictSettings),
        .target(name: "LedgerData", dependencies: ["LedgerDomain"], swiftSettings: strictSettings),
        .testTarget(name: "LedgerDomainTests", dependencies: ["LedgerDomain"], swiftSettings: strictSettings),
        .testTarget(
            name: "LedgerDataTests",
            dependencies: ["LedgerData"],
            resources: [.copy("Fixtures")],
            swiftSettings: strictSettings
        )
    ],
    swiftLanguageModes: [.v6]
)
