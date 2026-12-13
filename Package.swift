// swift-tools-version:5.9
// AwakeLid — keep your Mac awake with the lid closed. One button. MIT licensed.
import PackageDescription

let package = Package(
    name: "AwakeLid",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "AwakeLid", targets: ["AwakeLid"]),
    ],
    targets: [
        // Pure Foundation logic. No AppKit, so it builds and tests anywhere (macOS, Linux CI).
        .target(name: "AwakeLidCore"),

        // The macOS menu-bar app (AppKit + IOKit).
        .executableTarget(
            name: "AwakeLid",
            dependencies: ["AwakeLidCore"],
            linkerSettings: [
                .linkedFramework("IOKit", .when(platforms: [.macOS])),
                .linkedFramework("ServiceManagement", .when(platforms: [.macOS])),
                .linkedFramework("UserNotifications", .when(platforms: [.macOS])),
            ]
        ),

        .testTarget(name: "AwakeLidCoreTests", dependencies: ["AwakeLidCore"]),
    ]
)
