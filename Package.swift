// swift-tools-version:5.4
import PackageDescription

let package = Package(
    name: "QuietTicker",
    platforms: [
        .macOS(.v11)
    ],
    products: [
        .library(name: "QuietTickerCore", targets: ["QuietTickerCore"]),
        .executable(name: "QuietTicker", targets: ["QuietTickerApp"]),
        .executable(name: "QuietTickerCoreCheck", targets: ["QuietTickerCoreCheck"]),
        .executable(name: "QuietTickerSocketCheck", targets: ["QuietTickerSocketCheck"])
    ],
    targets: [
        .target(name: "QuietTickerCore"),
        .executableTarget(name: "QuietTickerApp", dependencies: ["QuietTickerCore"]),
        .executableTarget(name: "QuietTickerCoreCheck", dependencies: ["QuietTickerCore"]),
        .executableTarget(name: "QuietTickerSocketCheck", dependencies: ["QuietTickerCore"]),
        .testTarget(name: "QuietTickerCoreTests", dependencies: ["QuietTickerCore"])
    ]
)
