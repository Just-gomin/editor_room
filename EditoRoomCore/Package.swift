// swift-tools-version:5.9
import PackageDescription

// UI·UIKit 없이 Foundation만 쓰는 로직. Android(Kotlin)로 옮길 때 기준이 돼요.
let package = Package(
    name: "EditoRoomCore",
    defaultLocalization: "ko",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "EditoRoomCore", targets: ["EditoRoomCore"]),
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-markdown", .upToNextMinor(from: "0.9.0")),
    ],
    targets: [
        .target(
            name: "EditoRoomCore",
            dependencies: [.product(name: "Markdown", package: "swift-markdown")]
        ),
        .testTarget(name: "EditoRoomCoreTests", dependencies: ["EditoRoomCore"]),
    ]
)
