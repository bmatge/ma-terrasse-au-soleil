// swift-tools-version: 6.0
import PackageDescription

// Tout ce qui n'est pas de l'interface : modèles et client de l'API, favoris,
// règles d'affichage, textes et couleurs générés depuis shared/. Testable avec `swift test`.
let package = Package(
  name: "TerrasseKit",
  defaultLocalization: "fr",
  platforms: [.iOS(.v17), .macOS(.v14)],
  products: [
    .library(name: "TerrasseKit", targets: ["TerrasseKit"]),
  ],
  targets: [
    .target(name: "TerrasseKit", resources: [.process("Resources")]),
    .testTarget(name: "TerrasseKitTests", dependencies: ["TerrasseKit"]),
  ],
  swiftLanguageModes: [.v5]
)
