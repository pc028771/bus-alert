// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "BusAlert",
    platforms: [
        .iOS(.v17),
        .watchOS(.v10),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "BusAlertKit",
            targets: ["BusAlertKit"]
        )
    ],
    targets: [
        // Shared framework
        .target(
            name: "BusAlertKit",
            path: "BusAlertKit"
        ),
        // Unit & Integration tests (excludes UITests which require Xcode)
        .testTarget(
            name: "BusAlertTests",
            dependencies: ["BusAlertKit"],
            path: "BusAlertTests",
            exclude: ["UITests"]
        )
    ]
)
