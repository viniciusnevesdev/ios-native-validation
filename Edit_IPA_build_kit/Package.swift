// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "EditIPACore", platforms: [.iOS(.v16), .macOS(.v13)], products: [.library(name: "EditIPACore", targets: ["EditIPACore"])], targets: [.target(name: "EditIPACore"), .testTarget(name: "EditIPACoreTests", dependencies: ["EditIPACore"])])
