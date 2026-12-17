// swift-tools-version: 6.0
import CompilerPluginSupport
import PackageDescription

let maximumConcurrencySettings: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .unsafeFlags(["-strict-concurrency=complete", "-warn-concurrency"])
]

let package = Package(
    name: "Meridian",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "Demo", targets: ["Demo"]),
        .library(name: "Meridian", targets: ["Meridian"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-nio", from: "2.78.0"),
        .package(url: "https://github.com/vapor/websocket-kit.git", from: "2.16.0"),
        .package(url: "https://github.com/swift-server/swift-backtrace.git", from: "1.2.0"),
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.5.0"),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "600.0.0"..<"605.0.0"),
    ],
    targets: [
        .macro(
            name: "MeridianMacros",
            dependencies: [
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
            ],
            path: "MeridianMacros"
        ),
        .executableTarget(
            name: "Demo",
            dependencies: [
                .target(name: "Meridian"),
                .product(name: "Backtrace", package: "swift-backtrace"),
            ],
            path: "Demo",
            swiftSettings: maximumConcurrencySettings
        ),
        .target(
            name: "Meridian",
            dependencies: [
                .target(name: "MeridianMacros"),
                .product(name: "NIO", package: "swift-nio"),
                .product(name: "NIOConcurrencyHelpers", package: "swift-nio"),
                .product(name: "NIOHTTP1", package: "swift-nio"),
                .product(name: "NIOWebSocket", package: "swift-nio"),
                .product(name: "WebSocketKit", package: "websocket-kit"),
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ],
            path: "Meridian",
            swiftSettings: maximumConcurrencySettings
        ),
        .testTarget(
            name: "MeridianTests",
            dependencies: ["Meridian"],
            path: "MeridianTests",
            swiftSettings: maximumConcurrencySettings
        ),
        .testTarget(
            name: "MeridianMacrosTests",
            dependencies: [
                .target(name: "MeridianMacros"),
                .product(name: "SwiftSyntaxMacrosTestSupport", package: "swift-syntax"),
            ],
            path: "MeridianMacrosTests"
        ),
    ]
)
