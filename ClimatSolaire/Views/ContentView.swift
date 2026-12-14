//
//  ContentView.swift
//  ClimatSolaire
//
//  Created by tplocal on 04/12/2026.
//

import SwiftUI

struct ContentView: View {
    @Environment(AppState.self) private var appState   // état partagé (lieu + favoris)
    @State private var selectedTab: GaletTab = .climat  // onglet affiché
    @State private var showPlaces = false               // feuille « Lieux »
    @State private var solarVM: SolarViewModel
    @State private var budgetVM: BudgetViewModel

    /// Crée les view models partagés : Budget réutilise la production calculée par Soleil.
    init() {
            let solar = SolarViewModel(service: NASAPowerService(client: URLSessionClient()))
            let cre = CREService(resourceID: "c13d05e5-9e55-4d03-bf7e-042a2ade7e49")  // CRE option Base (data.gouv.fr), à déplacer dans Constants
            _solarVM = State(initialValue: solar)
            _budgetVM = State(initialValue: BudgetViewModel(cre: cre, solar: solar))
        }
    var body: some View {
        TabView(selection: $selectedTab) {
            ForEach(GaletTab.allCases) { tab in
                screen(for: tab)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Galet.background)
                    .toolbar(.hidden, for: .tabBar)
                    .tag(tab)
            }
        }
        // En-tête collé en haut
        .safeAreaInset(edge: .top) {
            GaletHeader(title: selectedTab.title,
                        placeName: appState.selectedPlace?.name,
                        onPlaceTap: { showPlaces = true },
                        onMenuTap: { showPlaces = true })
                .padding(.bottom, 6)
                .background(Galet.background)
        }
        .task(id: appState.selectedPlace) {
            await solarVM.load(for: appState.selectedPlace)
        }
        // Barre d'onglets collée en bas
        .safeAreaInset(edge: .bottom) {
            GaletTabBar(selection: $selectedTab)
                .padding(.bottom, 4)
        }
        // Feuille « Lieux et favoris » ouverte par ☰ ou par la puce du lieu
        .sheet(isPresented: $showPlaces) {
            TemporaryPlacesSheet()   // remplacé plus tard par PlacesView
        }
    }
    

    // Écran affiché pour chaque onglet
    @ViewBuilder
    private func screen(for tab: GaletTab) -> some View {
        if appState.selectedPlace == nil {
            // Aucun lieu choisi → invitation
            GaletStateView(state: LoadState<Void>.noPlace,
                           onRetry: {},
                           onChoosePlace: { showPlaces = true }) { _ in EmptyView() }
                .padding(GaletMetrics.screenPadding)
        } else {
            // chaque cas sera remplacé par le vrai écran (ClimatView…)
            switch tab {
            case .climat: ClimatView(onChoosePlace: { showPlaces = true })
            case .soleil: SoleilView(viewModel: solarVM, onChoosePlace: { showPlaces = true })
            case .budget: BudgetView(viewModel: budgetVM, onChoosePlace: { showPlaces = true })
            case .feux:   ComingSoon(tab: tab)
            }
        }
    }
}

// Provisoire (sera supprimé quand les vrais écrans seront prêts)

/// Écran « à venir » pour les onglets pas encore codés.
private struct ComingSoon: View {
    let tab: GaletTab
    @Environment(AppState.self) private var appState

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: tab.symbol).font(.galet(40, .heavy))
            Text("Écran \(tab.title) à venir").font(.galetHeadline)
            Text("Lieu : \(appState.selectedPlace?.name ?? "—")")
                .font(.galetBody).foregroundStyle(Galet.inkMuted)
        }
        .foregroundStyle(Galet.ink)
        .frame(maxWidth: .infinity, minHeight: 220)
        .clay()
        .padding(GaletMetrics.screenPadding)
    }
}

/// Feuille de test : choisir un lieu dans une petite liste.
private struct TemporaryPlacesSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    private let testPlaces = [
        Location(name: "Orléans",   latitude: 47.90, longitude: 1.91),
        Location(name: "Marseille", latitude: 43.30, longitude: 5.37),
        Location(name: "Ajaccio",   latitude: 41.93, longitude: 8.74)
    ]

    var body: some View {
        VStack(spacing: 14) {
            Text("Lieux (test)").font(.galetTitle).foregroundStyle(Galet.ink)
            ForEach(testPlaces) { place in
                Button(place.name) {
                    appState.selectedPlace = place
                    dismiss()
                }
                .buttonStyle(.clay)
                .frame(maxWidth: .infinity)
            }
            Spacer()
        }
        .padding(GaletMetrics.screenPadding)
        .padding(.top, 20)
        .background(Galet.background)
    }
}

#Preview {
    ContentView().environment(AppState())
}
