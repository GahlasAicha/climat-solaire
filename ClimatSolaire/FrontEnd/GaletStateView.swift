//
//  GaletStateView.swift
//  ClimatSolaire
//  Les 3 états obligatoires de chaque écran:
//  invitation tant qu'aucun lieu n'est choisi, chargement, erreur avec « Réessayer ».
//  Created by tplocal on 11/12/2026.
//

import SwiftUI

//  État d'un écran

/// Dans quelle situation se trouve un écran qui charge des données.
enum LoadState<Value> {
    case noPlace            // aucun lieu choisi → on invite à en choisir un
    case loading            // les données sont en train d'arriver
    case loaded(Value)      // c'est prêt : on a les données
    case failed(String)     // ça a échoué : on a le message d'erreur
}

//  Vue qui affiche le bon contenu selon l'état

struct GaletStateView<Value, Content: View>: View {
    let state: LoadState<Value>
    var onRetry: () -> Void          // action du bouton « Réessayer »
    var onChoosePlace: () -> Void    // action du bouton « Choisir un lieu »
    @ViewBuilder var content: (Value) -> Content   // ce que l'écran affiche quand c'est prêt

    var body: some View {
        switch state {
        case .noPlace:
            GaletMessageCard(
                sphere: .accent(70),
                title: "Où regarde-t-on ?",
                message: "Choisissez une ville, une adresse, ou faites un appui long sur la carte.",
                buttonTitle: "Choisir un lieu",
                action: onChoosePlace
            )

        case .loading:
            VStack(spacing: 16) {
                ProgressView()
                    .controlSize(.large)
                    .tint(Galet.accent)
                Text("Chargement des données…")
                    .font(.galetBody)
                    .foregroundStyle(Galet.inkMuted)
            }
            .frame(maxWidth: .infinity, minHeight: 260)
            .clay()
            .accessibilityElement(children: .combine)

        case .failed(let message):
            GaletMessageCard(
                sphere: .fire(70),
                title: "Oups, ça n'a pas marché",
                message: message,
                buttonTitle: "Réessayer",
                action: onRetry
            )

        case .loaded(let value):
            content(value)
        }
    }
}

// Carte de message (bille + titre + texte + bouton)

struct GaletMessageCard: View {
    let sphere: ClaySphere
    let title: String
    let message: String
    let buttonTitle: String
    let action: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            sphere
            Text(title)
                .font(.galet(22, .black))
                .foregroundStyle(Galet.ink)
            Text(message)
                .font(.galetBody)
                .foregroundStyle(Galet.inkMuted)
                .multilineTextAlignment(.center)
            Button(buttonTitle, action: action)
                .buttonStyle(.clayAccent)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .clay()
    }
}

// pot avce l'etat de back end (loadstateapp)
extension LoadStateapp{
    // convertit  l'etat d'un view model dun back end en etat d'ecran galet
    func galet (hasPlace: Bool) -> LoadState<Value>{
        guard hasPlace else {return .noPlace }
        switch self {
        case .idle , .loading : return  .loading
        case .loaded(let v): return .loaded(v)
        case .failed(let e): return .failed(e.errorDescription ?? "une erreur est servenue ")
        }
    }
}

// Aperçu : les 4 états

#Preview("Les états d'un écran") {
    ScrollView {
        VStack(spacing: 24) {
            GaletStateView(state: LoadState<String>.noPlace, onRetry: {}, onChoosePlace: {}) { Text($0) }
            GaletStateView(state: LoadState<String>.loading, onRetry: {}, onChoosePlace: {}) { Text($0) }
            GaletStateView(state: LoadState<String>.failed("Le serveur de la NASA ne répond pas. Vérifiez votre connexion."),
                           onRetry: {}, onChoosePlace: {}) { Text($0) }
            GaletStateView(state: LoadState<String>.loaded("+1,8 °C"), onRetry: {}, onChoosePlace: {}) { valeur in
                Text(valeur).font(.galetHero).foregroundStyle(Galet.heatInk)
                    .frame(maxWidth: .infinity).padding(20)
                    .clay(Galet.heat, radius: GaletMetrics.heroRadius)
            }
        }
        .padding(GaletMetrics.screenPadding)
    }
    .background(Galet.background)
}
