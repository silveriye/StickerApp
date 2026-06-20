// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "StickerApp",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(name: "StickerApp", targets: ["StickerApp"])
    ],
    dependencies: [],
    targets: [
        .target(
            name: "StickerApp",
            dependencies: [],
            path: "StickerApp"
        )
    ]
)
