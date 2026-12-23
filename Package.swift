// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "KoinFingerprint",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "KoinFingerprint", targets: ["KoinFingerprint"])
    ],
    targets: [
        .binaryTarget(
            name: "KoinFingerprint",
            url: "https://github.com/koinlatam/ios-sdk/releases/download/2.0.0/KoinFingerprint-xcframework.zip",
            checksum: "6d143c10d954f38a38e84c82f94e7dcc661b918ea861cc8216850c4aaaae6cff"
        )
    ]
)
