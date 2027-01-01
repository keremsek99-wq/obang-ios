// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ObangKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "ObangKit", targets: ["ObangKit"])
    ],
    targets: [
        .target(name: "ObangKit"),
        .testTarget(name: "ObangKitTests", dependencies: ["ObangKit"])
    ]
)
