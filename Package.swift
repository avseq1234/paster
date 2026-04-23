// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Paster",
    platforms: [
        .macOS(.v13),
    ],
    products: [
        .executable(name: "PasterApp", targets: ["PasterApp"]),
    ],
    targets: [
        .executableTarget(
            name: "PasterApp",
            path: "Sources/PasterApp"
        ),
        .testTarget(
            name: "PasterAppTests",
            dependencies: ["PasterApp"],
            path: "Tests/PasterAppTests"
        ),
    ]
)
