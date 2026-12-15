//
//  SoleilView.swift
//  ClimatSolaire
// fonctionalite : production solaire d'un toit
//  Created by tplocal on 14/12/2026.
//

import SwiftUI
import Charts

struct SoleilView: View {
    @Environment(AppState.self) private var appState
    let viewModel: SolarViewModel
    var onChoosePlace: () -> Void = {}

    private let monthNames = ["Jan", "Fév", "Mar", "Avr", "Mai", "Juin", "Juil", "Août", "Sep", "Oct", "Nov", "Déc"]

    var body: some View {
        ScrollView {
            VStack(spacing: GaletMetrics.stackSpacing) {
                inputCard

                GaletStateView(state: viewModel.state.galet(hasPlace: appState.selectedPlace != nil),
                               onRetry: { Task { await viewModel.load(for: appState.selectedPlace) } },
                               onChoosePlace: onChoosePlace) { data in
                    VStack(spacing: GaletMetrics.stackSpacing) {
                        heroCard(data)
                        monthlyChart(data)
                        methodCard
                    }
                }
            }
            .padding(GaletMetrics.screenPadding)
        }
        .refreshable { await viewModel.load(for: appState.selectedPlace) }   // tirer pour rafraîchir (chap. 10)
        .cacheToast(isShown: viewModel.showCacheToast)
    }

    //Saisie : puissance (kWc) ou surface (m²)

    private var inputCard: some View {
        @Bindable var vm = viewModel
        let isPower = vm.inputMode == .power

        return VStack(spacing: 12) {
            ClaySegmentedControl(options: SolarViewModel.InputMode.allCases,
                                 selection: $vm.inputMode) { $0.rawValue }
            HStack {
                Button {
                    withAnimation {
                        if isPower { vm.peakKWcInput = max(0.5, vm.peakKWcInput - 0.5) }
                        else       { vm.surfaceInput = max(2, vm.surfaceInput - 1) }
                    }
                } label: {
                    Image(systemName: "minus").frame(width: 30, height: 30)
                }
                .buttonStyle(ClayButtonStyle(radius: 27))
                .accessibilityLabel("Diminuer")

                Spacer()
                VStack(spacing: 2) {
                    Text(isPower ? "\(fr(vm.peakKWcInput)) kWc" : "\(fr(vm.surfaceInput, digits: 0)) m²")
                        .font(.galet(30, .black)).foregroundStyle(Galet.ink)
                        .contentTransition(.numericText())   // les chiffres défilent quand la valeur change
                    Text(isPower ? "puissance crête" : "≈ \(fr(vm.peakKWc)) kWc (rendement 20 %)")
                        .font(.galetCaption).foregroundStyle(Galet.inkMuted)
                }
                Spacer()

                Button {
                    withAnimation {
                        if isPower { vm.peakKWcInput = min(12, vm.peakKWcInput + 0.5) }
                        else       { vm.surfaceInput = min(80, vm.surfaceInput + 1) }
                    }
                } label: {
                    Image(systemName: "plus").frame(width: 30, height: 30)
                }
                .buttonStyle(.clayAccent)
                .accessibilityLabel("Augmenter")
            }
        }
        .padding(16)
        .clay()
    }

    //  Résultat

    /// Grande carte jaune : la production annuelle.
    private func heroCard(_ data: SolarData) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Votre toit produirait").font(.galetBody).foregroundStyle(Galet.sunInkSoft)
            Text("\(fr(data.annualKWh, digits: 0)) kWh")
                .font(.galet(50, .black)).foregroundStyle(Galet.sunInk)
                .lineLimit(1).minimumScaleFactor(0.6)
            Text("par an, avec \(fr(data.peakKWc)) kWc à \(appState.selectedPlace?.name ?? "")")
                .font(.galetBody).foregroundStyle(Galet.sunInkSoft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .accessibilityElement(children: .combine)   // VoiceOver lit la carte en une phrase
        .overlay(alignment: .topTrailing) { ClaySphere.sun(60).padding(16) }
        .clay(Galet.sun, radius: GaletMetrics.heroRadius, elevation: 1.2)
    }

    /// Détail mois par mois (graphique en barres).
    private func monthlyChart(_ data: SolarData) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Production mois par mois (kWh)").font(.galetCaption).foregroundStyle(Galet.inkMuted)
            Chart(data.months) { m in
                BarMark(x: .value("Mois", monthNames[m.month - 1]),
                        y: .value("kWh", m.kWh))
                    .foregroundStyle(Color(hex: "FBBF24").gradient)
                    .cornerRadius(6)
                    .accessibilityLabel(monthNames[m.month - 1])
                    .accessibilityValue("\(Int(m.kWh)) kilowattheures")
            }
            .frame(height: 200)
        }
        .padding(16)
        .clay()
    }

    /// Explication du modèle de calcul (§5 : « votre modèle de calcul doit être expliqué »).
    private var methodCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Comment c'est calculé").font(.galetHeadline).foregroundStyle(Galet.ink)
            Text("Production = rayonnement × jours du mois × kWc × PR × inclinaison")
                .font(.galet(13, .heavy)).foregroundStyle(Galet.ink)
            Text("""
                • Rayonnement : NASA POWER (ALLSKY_SFC_SW_DWN), ciel réel, surface horizontale, moyenne des 10 dernières années.
                • PR (ratio de performance) = \(fr(Constants.performanceRatio, digits: 2)) : pertes de l'onduleur, des câbles, de la chaleur et de la poussière.
                • Inclinaison : × \(fr(Constants.tiltCorrectionFactor, digits: 2)), un toit incliné reçoit plus qu'une surface horizontale.
                • Ordre de grandeur à comparer avec le simulateur européen PVGIS.
                """)
                .font(.galetCaption).foregroundStyle(Galet.inkSoft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .clayWell(radius: 22)
    }
}

/// Nombre à la française : 3,5
private func fr(_ value: Double, digits: Int = 1) -> String {
    value.formatted(.number.precision(.fractionLength(digits)).locale(Locale(identifier: "fr_FR")))
}
