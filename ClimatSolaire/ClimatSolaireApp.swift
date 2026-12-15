//
//  ClimatSolaireApp.swift
//  ClimatSolaire
//
//  Created by tplocal on 04/12/2026.
//

import SwiftUI

@main
struct ClimatSolaireApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appState)
                .preferredColorScheme(.light)
        }
    }
}
