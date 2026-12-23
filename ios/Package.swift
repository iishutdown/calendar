// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Timetable",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        // xtool picks these up by name: the app, and the widget extension.
        .library(name: "Timetable", targets: ["Timetable"]),
        .library(name: "TimetableWidget", targets: ["TimetableWidget"]),
    ],
    dependencies: [
        // Kept as its own package so its tests run on Linux, without the iOS SDK.
        .package(path: "TimetableCore"),
    ],
    targets: [
        .target(name: "Timetable", dependencies: ["TimetableUI", "TimetableCore"]),
        .target(
            name: "TimetableWidget",
            dependencies: ["TimetableUI", "TimetableCore"],
            // xtool starts extensions at _NSExtensionMain, so nothing refers to the widgets' own
            // _main and the linker strips all of their code. This keeps it.
            // See https://github.com/xtool-org/xtool/issues/313
            linkerSettings: [.unsafeFlags(["-Xlinker", "-u", "-Xlinker", "_main"])]
        ),
        .target(name: "TimetableUI", dependencies: ["TimetableCore"]),
    ],
    swiftLanguageModes: [.v5]
)
