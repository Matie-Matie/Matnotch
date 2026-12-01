// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Mattch",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "Mattch",
            path: "Sources/Mattch",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedLibrary("sqlite3")
            ]
        ),
        .testTarget(name: "MattchTests", dependencies: ["Mattch"])
    ]
)
