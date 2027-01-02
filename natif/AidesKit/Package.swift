// swift-tools-version: 6.3
// AidesKit — le noyau partagé par l'app native (iPhone, iPad, Mac, Apple Watch).
// Aucune dépendance : même règle que la PWA (AGENTS.md, règle 13). Le noyau ne connaît ni SwiftUI
// ni UIKit ; il compile aussi sur Linux, où tournent ses tests en intégration continue.
import PackageDescription

let package = Package(
    name: "AidesKit",
    defaultLocalization: "fr",
    platforms: [.iOS("27.0"), .macOS("27.0"), .watchOS("27.0")],
    products: [
        .library(name: "AidesModele", targets: ["AidesModele"]),
        .library(name: "AidesMoteur", targets: ["AidesMoteur"]),
        .library(name: "AidesBibliotheque", targets: ["AidesBibliotheque"]),
        .library(name: "AidesCompte", targets: ["AidesCompte"]),
    ],
    targets: [
        .target(name: "AidesModele", resources: [.process("Ressources")]),
        .target(name: "AidesMoteur", dependencies: ["AidesModele"]),
        .target(name: "AidesBibliotheque", dependencies: ["AidesModele", "AidesMoteur"]),
        .target(name: "AidesCompte", dependencies: ["AidesModele", "AidesMoteur", "AidesBibliotheque"]),
        .testTarget(name: "AidesCompteTests", dependencies: ["AidesCompte"], exclude: ["vecteurs-lien.json"]),
        .testTarget(name: "AidesBibliothequeTests", dependencies: ["AidesBibliotheque"], resources: [.process("vecteurs-pwa.json"), .process("vecteurs-echange.json"), .process("vecteurs-reprendre.json"), .process("vecteurs-apprendre.json"), .process("vecteurs-veille.json"), .process("vecteurs-ia.json"), .process("vecteurs-ecriture.json")]),
        .testTarget(name: "AidesModeleTests", dependencies: ["AidesModele"], exclude: ["vecteurs-edition.json", "vecteurs-markdown.json", "vecteurs-md-edition.json", "vecteurs-annotations.json"]),
        .testTarget(name: "AidesMoteurTests", dependencies: ["AidesMoteur"], resources: [.process("vecteurs-moment.json"), .process("vecteurs-fil.json"), .process("vecteurs-partage.json"), .process("vecteurs-historique.json")]),
    ],
    swiftLanguageModes: [.v6]
)
