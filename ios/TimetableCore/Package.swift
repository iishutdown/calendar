// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "TimetableCore",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [.library(name: "TimetableCore", targets: ["TimetableCore"])],
    targets: [
        .target(name: "TimetableCore"),
        .testTarget(name: "TimetableCoreTests", dependencies: ["TimetableCore"]),
    ],
    swiftLanguageModes: [.v5]
)
