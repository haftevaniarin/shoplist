// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ShopListCore",
    platforms: [.macOS(.v13), .iOS(.v17)],
    products: [.library(name: "ShopListCore", targets: ["ShopListCore"])],
    targets: [
        .target(name: "ShopListCore", path: "ShopList/Core"),
        .testTarget(name: "ShopListCoreTests", dependencies: ["ShopListCore"], path: "ShopListTests/Core")
    ]
)
