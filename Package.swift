// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "OrctaClean",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "OrctaClean", targets: ["OrctaClean"])
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.6.4")
    ],
    targets: [
        .executableTarget(
            name: "OrctaClean",
            dependencies: [
                .product(name: "Sparkle", package: "Sparkle")
            ]
        )
    ]
)
