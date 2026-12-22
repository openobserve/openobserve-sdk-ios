// swift-tools-version: 5.9

import PackageDescription
import Foundation

// A path dependency is identified by its directory name, which differs between checkouts.
let rootIdentity = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .lastPathComponent.lowercased()

let package = Package(
    name: "CoexistCompile",
    platforms: [.iOS(.v13)],
    products: [.library(name: "CoexistApp", targets: ["CoexistApp"])],
    dependencies: [.package(path: "../..")],
    targets: [
        .target(name: "OtherSDKStandIn"),
        .target(
            name: "CoexistApp",
            dependencies: [
                "OtherSDKStandIn",
                .product(name: "OpenObserveSessionReplay", package: rootIdentity)
            ]
        )
    ]
)
