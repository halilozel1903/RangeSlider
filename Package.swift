// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "RangeSlider",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
        .watchOS(.v10),
    ],
    products: [
        .library(name: "RangeSlider", targets: ["RangeSlider"]),
    ],
    targets: [
        .target(name: "RangeSlider"),
        .testTarget(name: "RangeSliderTests", dependencies: ["RangeSlider"]),
    ]
)
