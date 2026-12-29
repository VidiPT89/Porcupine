// swift-tools-version:5.9
import PackageDescription

// The rules of the game build and test on macOS without a simulator.
let package = Package(
    name: "Porcupine",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [
        .library(name: "PorcupineCore", targets: ["PorcupineCore"]),
    ],
    targets: [
        .target(
            name: "PorcupineCore",
            path: "Porcupine",
            sources: ["Engine", "Levels", "Persistence", "Localization"]
        ),
        .testTarget(
            name: "PorcupineTests",
            dependencies: ["PorcupineCore"],
            path: "PorcupineTests"
        ),
    ]
)
