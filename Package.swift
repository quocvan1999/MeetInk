// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "MeetInk",
    platforms: [.macOS(.v26)],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.11.2")
    ],
    targets: [
        .executableTarget(
            name: "MeetInk",
            dependencies: [.product(name: "Sparkle", package: "Sparkle")],
            linkerSettings: [
                .unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])
            ]
        )
    ]
)
