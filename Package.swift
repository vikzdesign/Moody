// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Moody",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "Moody",
            targets: ["MoodyApp"]
        )
    ],
    dependencies: [
    ],
    targets: [
        .executableTarget(
            name: "MoodyApp",
            path: "Sources/MoodyApp"
        )
    ]
)

