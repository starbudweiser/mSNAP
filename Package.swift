// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "mSNAP",
    defaultLocalization: "fr",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "mSNAP", targets: ["mSNAP"])
    ],
    targets: [
        .executableTarget(
            name: "mSNAP",
            path: "Sources/mSNAP"
        ),
        .testTarget(
            name: "mSNAPTests",
            dependencies: ["mSNAP"],
            path: "Tests/mSNAPTests"
        )
    ]
)
