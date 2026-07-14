// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SchoolRelayCore",
    platforms: [
        .iOS(.v14),
        .macOS(.v12)
    ],
    products: [
        .library(name: "SchoolRelayCore", targets: ["SchoolRelayCore"])
    ],
    targets: [
        .target(name: "SchoolRelayCore"),
        .testTarget(name: "SchoolRelayCoreTests", dependencies: ["SchoolRelayCore"])
    ],
    swiftLanguageVersions: [.v5]
)

