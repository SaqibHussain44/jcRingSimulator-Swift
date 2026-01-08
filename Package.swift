// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ring-sim-macos",
    platforms: [.macOS(.v12)],
    products: [
        .executable(name: "ring-sim", targets: ["RingSim"])
    ],
    targets: [
        .executableTarget(
            name: "RingSim",
            dependencies: []
        )
    ]
)
