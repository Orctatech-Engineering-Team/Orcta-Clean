// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "OrctaClean",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "OrctaClean", targets: ["OrctaClean"])
    ],
    targets: [
        .executableTarget(name: "OrctaClean")
    ]
)
