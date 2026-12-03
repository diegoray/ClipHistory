// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ClipHistory",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "ClipHistory", targets: ["ClipHistory"]),
    ],
    targets: [
        // Logika inti (model, penyimpanan, monitor clipboard) — bisa di-test.
        .target(name: "ClipHistoryCore"),
        // App menu bar (UI).
        .executableTarget(
            name: "ClipHistory",
            dependencies: ["ClipHistoryCore"]
        ),
        .testTarget(
            name: "ClipHistoryCoreTests",
            dependencies: ["ClipHistoryCore"]
        ),
    ]
)
