//
//  ContentView.swift
//  ClimatSolaire
//
//  Created by tplocal on 04/12/2026.
//

import SwiftUI

struct ContentView: View {
    @Environment(AppState.self) private var appState   // état partagé (lieu + favoris)
    @SceneStorage("selectedTab") private var selectedTab: GaletTab = .climat  // onglet affiché, retrouvé au relancement
    @State private var showPlaces = false               // feuille « Lieux »
    @State private var solarVM: SolarViewModel
    @State private var budgetVM: BudgetViewModel

    /// Crée les view models partagés : Budget réutilise la production calculée par Soleil.
    init() {
        let solar = SolarViewModel(service: NASAPowerService(client: URLSessionClient()))
        let cre = CREService(resourceID: Constants.creResourceID)  // tarifs CRE option Base (data.gouv.fr)
        _solarVM = State(initialValue: solar)
        _budgetVM = State(initialValue: BudgetViewModel(cre: cre, solar: solar))
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            ForEach(GaletTab.allCases) { tab in
                screen(for: tab)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    // En-tête posé sur chaque onglet : le contenu commence juste en dessous
                    .safeAreaInset(edge: .top, spacing: 0) {
                        GaletHeader(title: tab.title,
                                    placeName: appState.selectedPlace?.name,
                                    onPlaceTap: { showPlaces = true },
                                    onMenuTap: { showPlaces = true })
                            .padding(.bottom, 6)
                            .background(Galet.background)
                    }
                    // Espace réservé en bas pour que la barre d'onglets ne cache rien
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        Color.clear.frame(height: 90)
                    }
                    .background(Galet.background)
                    .toolbar(.hidden, for: .tabBar)   // on cache la barre d'iOS, on dessine la nôtre
                    .tag(tab)
            }
        }
        // La barre d'onglets flotte par-dessus, en bas
        .overlay(alignment: .bottom) {
            GaletTabBar(selection: $selectedTab)
                .padding(.bottom, 4)
        }
        // Recharge l'ensoleillement (écrans Soleil et Budget) quand le lieu change
        .task(id: appState.selectedPlace) {
            await solarVM.load(for: appState.selectedPlace)
        }
        // Feuille « Lieux et favoris » ouverte par ☰ ou par la puce du lieu
        .sheet(isPresented: $showPlaces) {
            PlacesView()
                .presentationDragIndicator(.visible)   // poignée en haut de la feuille
        }
    }

    // Écran affiché pour chaque onglet
    @ViewBuilder
    private func screen(for tab: GaletTab) -> some View {
        if appState.selectedPlace == nil {
            // Aucun lieu choisi → invitation (§3.2)
            GaletStateView(state: LoadState<Void>.noPlace,
                           onRetry: {},
                           onChoosePlace: { showPlaces = true }) { _ in EmptyView() }
                .padding(GaletMetrics.screenPadding)
        } else {
            switch tab {
            case .climat: ClimatView(onChoosePlace: { showPlaces = true })
            case .soleil: SoleilView(viewModel: solarVM, onChoosePlace: { showPlaces = true })
            case .budget: BudgetView(viewModel: budgetVM, onChoosePlace: { showPlaces = true })
            case .feux:   FeuxView(onChoosePlace: { showPlaces = true })
            }
        }
    }
}

#Preview {
    ContentView().environment(AppState())
}

// Vérifie Dynamic Type : le texte doit grandir sans casser la mise en page (annexe C.5)
#Preview("Grande police") {
    ContentView()
        .environment(AppState())
        .environment(\.dynamicTypeSize, .accessibility2)
}
