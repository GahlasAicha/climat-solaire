//
//  GaletTabBar.swift
//  ClimatSolaire
// Barre de navigation du bas , flotatnte et en relief
//  Created by tplocal on 11/12/2026.
//

import SwiftUI

//Les 4 onglets

/// Les quatre fonctionnalités de l'application.
enum GaletTab: String, CaseIterable, Identifiable {
    case climat, soleil, budget, feux

    var id: String { rawValue }

    /// Texte sous l'icône
    var title: String {
        switch self {
        case .climat: "Climat"
        case .soleil: "Soleil"
        case .budget: "Budget"
        case .feux:   "Feux"
        }
    }

    /// Nom de l'icône SF Symbols
    var symbol: String {
        switch self {
        case .climat: "thermometer.medium"
        case .soleil: "sun.max"
        case .budget: "chart.line.uptrend.xyaxis"
        case .feux:   "flame"
        }
    }
}

//  La barre

struct GaletTabBar: View {
    @Binding var selection: GaletTab   // l'onglet affiché
    @Namespace private var pastille 

    var body: some View {
        HStack(spacing: 0) {
            ForEach(GaletTab.allCases) { tab in
                let isSelected = tab == selection

                Button {
                    withAnimation(.spring(duration: 0.3)) { selection = tab }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.symbol)
                            .font(.galet(19, .heavy))
                            .foregroundStyle(isSelected ? Color.white : Galet.inkMuted)
                            .frame(width: 52, height: 36)
                            .background {
                                if isSelected {
                                    Capsule()
                                        .fill(.galetAccent)
                                        .matchedGeometryEffect(id: "pastille", in: pastille)
                                        .shadow(color: Galet.accent.opacity(0.4), radius: 5, x: 3, y: 5)
                                }
                            }
                        Text(tab.title)
                            .font(.galet(11, isSelected ? .black : .heavy))
                            .foregroundStyle(isSelected ? Galet.accentText : Galet.inkMuted)
                    }
                    .frame(maxWidth: .infinity, minHeight: 60)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
                .accessibilityAddTraits(isSelected ? [.isSelected, .isButton] : .isButton)
            }
        }
        .padding(.horizontal, 6)
        .frame(height: 76)
        .clay(radius: 38, elevation: 1.1)
        .padding(.horizontal, 16)
    }
}

//  Aperçu

#Preview("Barre d'onglets") {
    @Previewable @State var tab: GaletTab = .climat

    VStack {
        Spacer()
        Text("Onglet choisi : \(tab.title)")
            .font(.galetHeadline)
            .foregroundStyle(Galet.ink)
        Spacer()
        GaletTabBar(selection: $tab)
    }
    .background(Galet.background)
}
