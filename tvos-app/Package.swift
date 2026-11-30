// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MyIPTVCore",
    platforms: [
        .tvOS(.v17)
    ],
    products: [
        .library(name: "MyIPTVCore", targets: ["MyIPTVCore"])
    ],
    dependencies: [
        .package(url: "https://github.com/rsalesas/VLCKit.git", from: "3.6.6")
    ],
    targets: [
        .target(
            name: "MyIPTVCore",
            dependencies: [
                .product(name: "VLCKit", package: "VLCKit", condition: .when(platforms: [.tvOS]))
            ],
            path: "MyIPTV",
            exclude: ["Resources/Info.plist"]
        )
    ]
)
