// swift-tools-version: 6.0
import PackageDescription
let package = Package(name:"FitCore", platforms:[.macOS(.v14),.iOS(.v17)], products:[.library(name:"FitCore",targets:["FitCore"])], targets:[.target(name:"FitCore",path:"Core"),.testTarget(name:"FitCoreTests",dependencies:["FitCore"],path:"Tests")])
