// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "GNUstepSwift",
    products: [.library(name: "GNUstepSwift", targets: ["GNUstepSwift"])],
    targets: [
        .systemLibrary(name: "CGNUstepObjC", pkgConfig: "libobjc"),
        .target(name: "GNUstepSwift", dependencies: ["CGNUstepObjC"]),
    ]
)
