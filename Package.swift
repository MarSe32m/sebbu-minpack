// swift-tools-version: 6.3
import PackageDescription

let package = Package(
    name: "sebbu-minpack",
    platforms: [
        .macOS(.v26),
        .iOS(.v26),
        .tvOS(.v26),
        .watchOS(.v26)
    ],
    products: [
        .library(name: "SebbuMinpack", targets: ["SebbuMinpack"])
    ],
    dependencies: [
        .package(url: "https://github.com/MarSe32m/sebbu-cminpack.git", exact: "1.3.16")
    ],
    targets: [
        .target(
            name: "SebbuMinpack",
            dependencies: [
                .product(name: "CMinpack", package: "sebbu-cminpack")
            ],
            swiftSettings: [
                .enableExperimentalFeature("Lifetimes")
            ]
        ),
        .testTarget(
            name: "MinpackTests",
            dependencies: ["SebbuMinpack"]
        ),
        .executableTarget(
            name: "Examples",
            dependencies: ["SebbuMinpack"],
            path: "Examples"
        ),
    ],
    swiftLanguageModes: [.v6]
)
