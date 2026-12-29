// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Lookin",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Lookin", targets: ["Lookin"])
    ],
    targets: [
        .executableTarget(
            name: "Lookin",
            path: "Sources/Lookin",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("Vision"),
                .linkedFramework("CoreML"),
                .linkedFramework("CryptoKit"),
                .linkedFramework("LocalAuthentication"),
                .linkedFramework("Security"),
                .linkedFramework("CoreWLAN"),
                .linkedFramework("CoreLocation"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("Accelerate"),
                .linkedFramework("IOKit")
            ]
        )
    ]
)
