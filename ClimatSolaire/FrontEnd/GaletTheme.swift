//
//  GaletTheme.swift
//  ClimatSolaire
//  theme visuel : couleurs , typographie  ,espacement
//
//  Created by tplocal on 11/12/2026.
//

import SwiftUI


// couleur deouis un hexadecimal
extension Color {
    // cree une couleur a partir d'un code hexadecimal "#RRGGBB" ou "RRGGBB"
    init(hex: String , opacity: Double = 1){
        let cleaned = hex.trimmingCharacters(in:CharacterSet(charactersIn: "#"))
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        self.init(
            .sRGB,
             red: Double((value >> 16) & 0xFF) / 255,
             green: Double((value >> 8) & 0xFF) / 255,
             blue: Double(value & 0xFF) / 255,
             opacity: opacity
        )
    }
}

// palette
enum Galet {
    
    // Fonds et surfaces
    static let background  = Color(hex: "E7E2F3")   // fond lavande de l'app
        static let surface = Color(hex: "F7F4FD")   // cartes en relief
        static let well    = Color(hex: "DED7EE")   // zones « en creux »

        // Textes
        static let ink          = Color(hex: "3B2E5A")   // texte principal
        static let inkMuted     = Color(hex: "6B5E86")   // texte secondaire (contraste ≥ 4,5:1)
        static let inkSoft      = Color(hex: "4C4166")   // texte dans les creux

        // Teinte des ombres (violet désaturé)
        static let shadowTint   = Color(hex: "6E5AAA")

        // Accent principal (boutons actifs, onglet sélectionné)
        static let accent       = Color(hex: "7C3AED")
        static let accentLight  = Color(hex: "C4B5FD")
        static let accentText   = Color(hex: "5B21B6")

        // Couleurs « thématiques » des quatre fonctionnalités
        static let heat         = Color(hex: "FFD7C2")   // carte réchauffement (pêche)
        static let heatInk      = Color(hex: "4A1D0B")
        static let heatInkSoft  = Color(hex: "7A3418")

        static let sun          = Color(hex: "FFEFAE")   // carte production (jaune)
        static let sunInk       = Color(hex: "3D2B00")
        static let sunInkSoft   = Color(hex: "7A5A00")

        static let money        = Color(hex: "FBD3E6")   // carte rentabilité (rose)
        static let moneyInk     = Color(hex: "500724")
        static let moneyInkSoft = Color(hex: "9D174D")

        static let fire         = Color(hex: "FFE0C7")   // carte feux (orange clair)
        static let fireInk      = Color(hex: "431407")
        static let fireInkSoft  = Color(hex: "9A3412")

        static let danger       = Color(hex: "9F1239")
    
       ///   ECHELLE FROID -> CHAUD pour colorer les tempareatures (0 plus froid , 1 plus chaud )
    static let  temperatureScale: [Color] = [
        "93C5FD", "A5B4FC", "C4B5FD", "F0ABFC", "F9A8D4",
        "FDA4AF", "FDBA74", "FB923C", "F97316"
    ].map { Color(hex: $0) }
    
    /// couleur de l'echelle  pour une fractiobn entre  0 et 1
    static func temperatureColor (_ fraction: Double) -> Color {
        let clamped = min(max(fraction, 0), 1)
        let index = Int((clamped * Double(temperatureScale.count - 1)).rounded())
        return temperatureScale[index]
    }
}

// typographie
// on utilise SF Rounded (police système arrondie)
extension Font {
    /// Police Galet. Jusqu'à 27 pt, on prend le style sémantique de taille la plus proche :
    /// le texte grandit alors avec le réglage « Taille du texte » (Dynamic Type, annexe C).
    /// Les gros chiffres décoratifs (28 pt et plus) gardent une taille fixe.
    static func galet(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        guard size < 28 else { return .system(size: size, weight: weight, design: .rounded) }
        return .system(textStyle(near: size), design: .rounded, weight: weight)
    }

    /// Style sémantique dont la taille par défaut est la plus proche.
    private static func textStyle(near size: CGFloat) -> Font.TextStyle {
        switch size {
        case ..<12: .caption2      // 11 pt
        case ..<13: .caption       // 12 pt
        case ..<15: .footnote      // 13 pt
        case ..<16: .subheadline   // 15 pt
        case ..<17: .callout       // 16 pt
        case ..<19: .headline      // 17 pt
        case ..<21: .title3        // 20 pt
        case ..<25: .title2        // 22 pt
        default:    .title         // 28 pt
        }
    }

    static let galetHero     = galet(72, .black)  // le gros chiffre d'un écran (décoratif, taille fixe)

    // Polices sémantiques : elles suivent le réglage « Taille du texte » (Dynamic Type, annexe C)
    static let galetTitle    = Font.system(.title,       design: .rounded, weight: .black)  // titre d'écran (28 pt par défaut)
    static let galetHeadline = Font.system(.headline,    design: .rounded, weight: .heavy)  // 17 pt
    static let galetBody     = Font.system(.subheadline, design: .rounded, weight: .bold)   // 15 pt
    static let galetCaption  = Font.system(.caption,     design: .rounded, weight: .heavy)  // 12 pt
}

// MARK: - Espacements et rayons

enum GaletMetrics {
    static let screenPadding: CGFloat = 18
    static let stackSpacing: CGFloat  = 14
    static let cardRadius: CGFloat    = 32
    static let heroRadius: CGFloat    = 38
    static let tileRadius: CGFloat    = 28
    static let minTouch: CGFloat      = 44   // taille minimale d'une zone tactile
}
