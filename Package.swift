// swift-tools-version:6.0
// TodoSniper - Create tasks from any text selection

import PackageDescription

let package = Package(
    name: "TodoSniper",
    platforms: [.macOS(.v15)],
    products: [.executable(name: "todosniper", targets: ["TodoSniper"])],
    targets: [.executableTarget(name: "TodoSniper", swiftSettings: [.swiftLanguageMode(.v6)])]
)
