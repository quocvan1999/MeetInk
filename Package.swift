// swift-tools-version: 6.2
import PackageDescription

// Run scripts/fetch-tinyasr.sh before building: it produces vendor/lib/libtinyasr.a.
let package = Package(
    name: "MeetInk",
    platforms: [.macOS(.v26)],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.11.2"),
        .package(url: "https://github.com/groue/GRDB.swift", from: "7.0.0")
    ],
    targets: [
        .systemLibrary(name: "CTinyASR"),
        .executableTarget(
            name: "MeetInk",
            dependencies: [
                "CTinyASR",
                .product(name: "Sparkle", package: "Sparkle"),
                .product(name: "GRDB", package: "GRDB.swift")
            ],
            linkerSettings: [
                .linkedLibrary("tinyasr"),
                .unsafeFlags(["-Lvendor/lib", "-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])
            ]
        )
    ]
)
