// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "LanguageWorkbench",
    platforms: [
        .macOS(.v14),
        .iOS(.v17)
    ],
    products: [
        .library(
            name: "LanguageWorkbenchCore",
            targets: ["LanguageWorkbenchCore"]
        ),
        .library(
            name: "LanguageWorkbenchViews",
            targets: ["LanguageWorkbenchViews"]
        )
    ],
    targets: [
        .target(name: "LanguageWorkbenchCore"),
        .target(
            name: "LanguageWorkbenchViews",
            dependencies: ["LanguageWorkbenchCore"]
        ),
        .testTarget(
            name: "LanguageWorkbenchCoreTests",
            dependencies: ["LanguageWorkbenchCore"]
        )
    ],
    swiftLanguageModes: [.v6]
)
