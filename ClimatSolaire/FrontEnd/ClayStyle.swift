//
//  ClayStyle.swift
//  ClimatSolaire
//   principe : une surface en relief  = une ombre portée violette en bas a droite + deux ombres interieurs qui utilisent .shadow(.inner(....))
//  Created by tplocal on 11/12/2026.
//

import SwiftUI

// surface en relief

/// fond bombé reutilisable  .clay()  sur n'importe quelle vue
struct ClaySurface: ViewModifier {
    var color: Color = Galet.surface
    var radius: CGFloat = GaletMetrics.cardRadius
    var tint: Color = Galet.shadowTint
    var elevation: CGFloat = 1   // 0,5 = discret ; 1 = normal ; 1,3 = très en relief

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(
                        color
                            .shadow(.inner(color: .white.opacity(0.9), radius: 8 * elevation, x: 6 * elevation, y: 6 * elevation))
                            .shadow(.inner(color: tint.opacity(0.14), radius: 8 * elevation, x: -6 * elevation, y: -6 * elevation))
                    )
                    .shadow(color: tint.opacity(0.24), radius: 13 * elevation, x: 10 * elevation, y: 10 * elevation)
            )
    }
}

//  Surface en creux

/// Zone « enfoncée » : champs de saisie, contrôle segmenté, encadrés d'info.
struct ClayWell: ViewModifier {
    var color: Color = Galet.well
    var radius: CGFloat = 26

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(
                        color
                            .shadow(.inner(color: Galet.shadowTint.opacity(0.25), radius: 6, x: 6, y: 6))
                            .shadow(.inner(color: .white.opacity(0.8), radius: 6, x: -6, y: -6))
                    )
            )
    }
}

extension View {
    /// Pose la vue sur une surface en relief.
    func clay(_ color: Color = Galet.surface,
              radius: CGFloat = GaletMetrics.cardRadius,
              elevation: CGFloat = 1) -> some View {
        modifier(ClaySurface(color: color, radius: radius, elevation: elevation))
    }

    /// Pose la vue dans un creux.
    func clayWell(_ color: Color = Galet.well, radius: CGFloat = 26) -> some View {
        modifier(ClayWell(color: color, radius: radius))
    }
}

// Sphère 3D

/// Bille en volume (soleil , piece , bouton actif ). Le reflet est en haut à gauche.
struct ClaySphere: View {
    var highlight: Color
    var base: Color
    var shade: Color
    var size: CGFloat = 42

    var body: some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [highlight, base, shade],
                    center: UnitPoint(x: 0.35, y: 0.3),
                    startRadius: 0,
                    endRadius: size * 0.75
                )
            )
            .frame(width: size, height: size)
            .shadow(color: shade.opacity(0.35), radius: size * 0.15, x: size * 0.08, y: size * 0.14)
            .accessibilityHidden(true)
    }

    // Sphères
    static func sun(_ size: CGFloat = 42) -> ClaySphere {
        ClaySphere(highlight: Color(hex: "FFF6C4"), base: Color(hex: "FFC83D"), shade: Color(hex: "F08A00"), size: size)
    }
    static func coin(_ size: CGFloat = 42) -> ClaySphere {
        ClaySphere(highlight: Color(hex: "FFE4F1"), base: Color(hex: "F472B6"), shade: Color(hex: "BE185D"), size: size)
    }
    static func fire(_ size: CGFloat = 42) -> ClaySphere {
        ClaySphere(highlight: Color(hex: "FFEDD5"), base: Color(hex: "FB923C"), shade: Color(hex: "C2410C"), size: size)
    }
    static func accent(_ size: CGFloat = 42) -> ClaySphere {
        ClaySphere(highlight: Galet.accentLight, base: Galet.accent, shade: Galet.accentText, size: size)
    }
}

/// Dégradé « accent » utilisé pour les boutons et l'onglet actifs.
extension ShapeStyle where Self == RadialGradient {
    static var galetAccent: RadialGradient {
        RadialGradient(colors: [Galet.accentLight, Galet.accent],
                       center: UnitPoint(x: 0.35, y: 0.25),
                       startRadius: 0, endRadius: 40)
    }
}

// Aperçu

#Preview("Relief, creux, sphères") {
    VStack(spacing: 30) {
        Text("En relief")
            .font(.galetHeadline)
            .frame(maxWidth: .infinity).padding(24)
            .clay()
        Text("Carte Climat très en relief")
            .font(.galetHeadline).foregroundStyle(Galet.heatInk)
            .frame(maxWidth: .infinity).padding(24)
            .clay(Galet.heat, radius: GaletMetrics.heroRadius, elevation: 1.3)
        Text("En creux")
            .font(.galetHeadline)
            .frame(maxWidth: .infinity).padding(24)
            .clayWell()
        HStack(spacing: 20) {
            ClaySphere.sun(); ClaySphere.coin(); ClaySphere.fire(); ClaySphere.accent()
        }
        Capsule().fill(.galetAccent).frame(width: 120, height: 44)
    }
    .foregroundStyle(Galet.ink)
    .padding(30)
    .frame(maxHeight: .infinity)
    .background(Galet.background)
}
    
    

