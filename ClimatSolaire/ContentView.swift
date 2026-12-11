//
//  ContentView.swift
//  ClimatSolaire
//
//  Created by tplocal on 04/12/2026.
//

import SwiftUI

struct ContentView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        VStack(spacing: 16) {
            Text(appState.selectedPlace?.name ?? "Aucun lieu choisi")
            Button("Choisir Orléans (test)") {
                appState.selectedPlace = Place(name: "Orléans", latitude: 47.9, longitude: 1.9)
            }
        }
        .padding()
    }
}

#Preview {
    ContentView().environment(AppState())
}
