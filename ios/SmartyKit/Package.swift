// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "SmartyKit",
    platforms: [
        .iOS(.v17),
        .macOS(.v14), // lets you run `swift test` on your Mac without a simulator
    ],
    products: [
        .library(name: "SmartyKit", targets: ["SmartyKit"]),
    ],
    targets: [
        .target(name: "SmartyKit"),
        .testTarget(name: "SmartyKitTests", dependencies: ["SmartyKit"]),
    ]
)
