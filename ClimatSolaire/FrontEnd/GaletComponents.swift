//
//  GaletComponents.swift
//  ClimatSolaire
//  Composants reutilisables du theme Galet
//  Created by tplocal on 11/12/2026.
//

import SwiftUI


// Bouton

/// style de bouton  : en relief au repos , il s'enfonce quand on appui
struct ClayButtonStyle: ButtonStyle {
    enum Kind { case plain, accent }
    var kind: Kind = .plain
    var radius: CGFloat = 27

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.galet(15, .heavy))
            .foregroundStyle(kind == .accent ? Color.white : Galet.ink)
            .padding(.horizontal, 18)
            .frame(minHeight: 54)
            .background {
                if kind == .accent {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(.galetAccent)
                        .shadow(color: Galet.accent.opacity(0.4), radius: 6, x: 4, y: 6)
                }
            }
            .modifier(PlainClayIfNeeded(active: kind == .plain, radius: radius))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }

    private struct PlainClayIfNeeded: ViewModifier {
        let active: Bool
        let radius: CGFloat
        func body(content: Content) -> some View {
            if active { content.clay(radius: radius, elevation: 0.7) } else { content }
        }
    }
}

extension ButtonStyle where Self == ClayButtonStyle {
    static var clay: ClayButtonStyle { ClayButtonStyle() }
    static var clayAccent: ClayButtonStyle { ClayButtonStyle(kind: .accent) }
}

//  Contrôle segmenté en creux

/// Choix entre plusieurs options (ex. « Graphique » / « Année par année »).
struct ClaySegmentedControl<Option: Hashable & Identifiable>: View {
    let options: [Option]
    @Binding var selection: Option
    let label: (Option) -> String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion   // réglage « Réduire les animations »

    var body: some View {
        HStack(spacing: 6) {
            ForEach(options) { option in
                let isSelected = option == selection
                Button {
                    withAnimation(reduceMotion ? nil : .spring(duration: 0.25)) { selection = option }
                } label: {
                    Text(label(option))
                        .font(.galet(14, .heavy))
                        .foregroundStyle(isSelected ? Galet.ink : Galet.inkMuted)
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .background {
                            if isSelected {
                                Color.clear.clay(radius: 21, elevation: 0.45)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])   // VoiceOver : « Graphique, sélectionné »
            }
        }
        .padding(6)
        .clayWell()
    }
}

//  Tuile de statistique

/// Petite carte « valeur + libellé » (ex. Détections : 1 284).
struct ClayStatTile: View {
    let title: String
    let value: String
    var color: Color = Galet.surface
    var titleColor: Color = Galet.inkMuted
    var valueColor: Color = Galet.ink

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.galetCaption).foregroundStyle(titleColor)
            Text(value).font(.galet(22, .black)).foregroundStyle(valueColor)
                .minimumScaleFactor(0.7).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14).padding(.vertical, 12)
        .clay(color, radius: GaletMetrics.tileRadius, elevation: 0.8)
        .accessibilityElement(children: .combine)   // lue d'un bloc : « Détections, 1 284 »
    }
}

//  En-tête d'écran

/// Bouton ☰ (lieux et favoris) + titre de l'écran + puce du lieu courant.
struct GaletHeader: View {
    let title: String
    let placeName: String?
    var onPlaceTap: () -> Void
    var onMenuTap: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onMenuTap) {
                Image(systemName: "line.3.horizontal")
                    .font(.galet(18, .heavy))
                    .frame(width: 48, height: 48)
            }
            .buttonStyle(ClayButtonStyle(radius: 24))
            .accessibilityLabel("Lieux et favoris")

            Text(title).font(.galetTitle).foregroundStyle(Galet.ink)
                .accessibilityAddTraits(.isHeader)   // VoiceOver : titre d'écran

            Spacer(minLength: 8)

            Button(action: onPlaceTap) {
                HStack(spacing: 4) {
                    Text(placeName ?? "Choisir un lieu").lineLimit(1)
                    Image(systemName: "chevron.down").font(.galet(12, .black))
                }
                .frame(minHeight: 44)
            }
            .buttonStyle(ClayButtonStyle(radius: 22))
            .accessibilityLabel(placeName.map { "Lieu : \($0)" } ?? "Choisir un lieu")
            .accessibilityHint("Ouvre la liste des lieux et des favoris")
        }
        .padding(.horizontal, GaletMetrics.screenPadding)
        .padding(.top, 8)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // l'en-tête a une hauteur fixe : on limite la taille du texte
    }
}

// Bandeau « données du cache »

/// Petit message affiché 2 s quand la réponse NASA POWER vient du cache.
struct CacheToast: View {
    var body: some View {
        Label("Données lues depuis le cache", systemImage: "arrow.clockwise")
            .font(.galet(13, .heavy))
            .foregroundStyle(.white)
            .padding(.horizontal, 14).padding(.vertical, 8)
            .background(Capsule().fill(Galet.ink))
            .shadow(color: Galet.shadowTint.opacity(0.35), radius: 10, y: 6)
            .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

/// Pose le bandeau en bas de la vue ; l'animation respecte « Réduire les animations ».
private struct CacheToastModifier: ViewModifier {
    let isShown: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if isShown { CacheToast().padding(.bottom, 12) }
            }
            .animation(reduceMotion ? nil : .spring(duration: 0.3), value: isShown)
    }
}

extension View {
    /// Affiche le bandeau de cache en bas de la vue quand `isShown` est vrai.
    func cacheToast(isShown: Bool) -> some View {
        modifier(CacheToastModifier(isShown: isShown))
    }
}


// Aperçu

private enum DemoChoice: String, CaseIterable, Identifiable {
    case chart = "Graphique", cards = "Cartes"
    var id: String { rawValue }
}

#Preview("Composants") {
    @Previewable @State var choice: DemoChoice = .chart

    VStack(spacing: 20) {
        GaletHeader(title: "Climat", placeName: "Orléans", onPlaceTap: {}, onMenuTap: {})
        ClaySegmentedControl(options: DemoChoice.allCases, selection: $choice) { $0.rawValue }
        HStack(spacing: 12) {
            ClayStatTile(title: "Détections", value: "1 284",
                         color: Galet.fire, titleColor: Galet.fireInkSoft, valueColor: Galet.fireInk)
            ClayStatTile(title: "Jour le plus actif", value: "12 août")
        }
        HStack {
            Button("Ma position") {}.buttonStyle(.clay)
            Button("Chercher") {}.buttonStyle(.clayAccent)
        }
        CacheToast()
    }
    .padding(GaletMetrics.screenPadding)
    .frame(maxHeight: .infinity)
    .background(Galet.background)
}
