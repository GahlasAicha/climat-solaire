//
//  BudgetView.swift
//  ClimatSolaire
// investisement d'un toit solaire
//  Created by tplocal on 14/12/2026.
//

import SwiftUI
import Charts

struct BudgetView: View {
    @Environment(AppState.self) private var appState
    let viewModel: BudgetViewModel
    var onChoosePlace: () -> Void = {}

    var body: some View {
        ScrollView {
            GaletStateView(state: viewModel.state.galet(hasPlace: appState.selectedPlace != nil),
                           onRetry: { Task { await viewModel.retry(place: appState.selectedPlace) } },
                           onChoosePlace: onChoosePlace) { data in
                VStack(spacing: GaletMetrics.stackSpacing) {
                    heroCard(data)
                    gainsChart(data)
                    settingsCard
                    tariffsCard(data)
                }
            }
            .padding(GaletMetrics.screenPadding)
        }
        .task { await viewModel.loadPrice() }
    }

    // Le résultat : temps de retour et gain annuel

    private func heroCard(_ data: BudgetData) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Votre installation est amortie en")
                .font(.galetBody).foregroundStyle(Galet.moneyInkSoft)
            Text(data.result.paybackYears.map { "≈ \(fr($0)) ans" } ?? "plus de \(data.inputs.horizonYears) ans")
                .font(.galet(46, .black)).foregroundStyle(Galet.moneyInk)
                .lineLimit(1).minimumScaleFactor(0.6)
            HStack(spacing: 10) {
                ClayStatTile(title: "Gain la 1re année", value: euros(data.result.firstYearGain),
                             color: Color(hex: "FDE7F1"), titleColor: Galet.moneyInkSoft, valueColor: Galet.moneyInk)
                ClayStatTile(title: "Coût de l'installation", value: euros(data.inputs.installationCost),
                             color: Color(hex: "FDE7F1"), titleColor: Galet.moneyInkSoft, valueColor: Galet.moneyInk)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .accessibilityElement(children: .combine)   // VoiceOver lit la carte en une phrase
        .overlay(alignment: .topTrailing) { ClaySphere.coin(54).padding(16) }
        .clay(Galet.money, radius: GaletMetrics.heroRadius, elevation: 1.2)
    }

    // Graphique des gains cumulés comparés au coût

    private func gainsChart(_ data: BudgetData) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Gains cumulés comparés au coût")
                .font(.galetCaption).foregroundStyle(Galet.inkMuted)
            Chart {
                ForEach(Array(data.result.cumulativeGains.enumerated()), id: \.offset) { item in
                    AreaMark(x: .value("Année", Double(item.offset + 1)),
                             y: .value("Gains cumulés", item.element))
                        .foregroundStyle(Galet.accent.opacity(0.15))
                    LineMark(x: .value("Année", Double(item.offset + 1)),
                             y: .value("Gains cumulés", item.element))
                        .foregroundStyle(Galet.accent)
                        .lineStyle(StrokeStyle(lineWidth: 3))
                }
                RuleMark(y: .value("Coût", data.inputs.installationCost))
                    .foregroundStyle(Color(hex: "BE185D"))
                    .lineStyle(StrokeStyle(lineWidth: 2, dash: [6, 4]))
                    .annotation(position: .top, alignment: .leading) {
                        Text("Coût : \(euros(data.inputs.installationCost))")
                            .font(.galetCaption).foregroundStyle(Galet.moneyInkSoft)
                    }
                if let payback = data.result.paybackYears {
                    RuleMark(x: .value("Retour", payback))
                        .foregroundStyle(Galet.inkMuted)
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                }
            }
            .chartXAxisLabel("Années")
            .chartYAxis {
                AxisMarks { value in
                    AxisGridLine()
                    AxisValueLabel { if let v = value.as(Double.self) { Text(euros(v)) } }
                }
            }
            .frame(height: 220)
        }
        .padding(16)
        .clay()
    }

    // Hypothèses modifiables

    private var settingsCard: some View {
        @Bindable var vm = viewModel
        return VStack(alignment: .leading, spacing: 14) {
            Text("Vos hypothèses").font(.galetHeadline).foregroundStyle(Galet.ink)

            VStack(alignment: .leading, spacing: 4) {
                row("Coût de votre devis", euros(vm.installationCost))
                Slider(value: $vm.installationCost, in: 2_000...25_000, step: 100).tint(Galet.accent)
                HStack {
                    Text("Référence 2026 : \(euros(Constants.installationPricePerKWc)) / kWc → \(euros(vm.referenceCost))")
                        .font(.galetCaption).foregroundStyle(Galet.inkMuted)
                    Spacer()
                    if vm.customCost != nil {
                        Button("Prix de référence") { vm.resetCost() }
                            .font(.galetCaption).foregroundStyle(Galet.accentText)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                row("Part consommée chez vous", percent(vm.selfConsumption))
                Slider(value: $vm.selfConsumption, in: 0...1, step: 0.05).tint(Galet.accent)
            }

            VStack(alignment: .leading, spacing: 4) {
                row("Hausse du prix de l'électricité", "\(percent(vm.priceInflation)) / an")
                Slider(value: $vm.priceInflation, in: 0...0.06, step: 0.005).tint(Galet.accent)
            }
        }
        .padding(16)
        .clay()
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).font(.galetBody).foregroundStyle(Galet.ink)
            Spacer()
            Text(value).font(.galet(16, .black)).foregroundStyle(Galet.ink)
        }
    }

    // Tarifs utilisés et sources

    private func tariffsCard(_ data: BudgetData) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Tarifs utilisés").font(.galetHeadline).foregroundStyle(Galet.ink)
            Text("""
                • Électricité : \(fr(data.inputs.electricityPrice, digits: 4)) €/kWh, tarif bleu option Base 6 kVA, en vigueur depuis le \(frDate(data.tariffStart)) (CRE, data.gouv.fr).
                • Rachat du surplus : \(fr(data.inputs.feedInTariff, digits: 3)) €/kWh (tarif EDF OA, arrêté du 1er juin 2026).
                • Production : \(fr(data.inputs.annualProductionKWh, digits: 0)) kWh/an (écran Soleil).
                • Les panneaux perdent \(percent(data.inputs.annualDegradation)) de production par an ; simulation sur \(data.inputs.horizonYears) ans.
                • Chaque kWh consommé fait économiser le prix du kWh ; chaque kWh injecté rapporte le tarif de rachat.
                """)
                .font(.galetCaption).foregroundStyle(Galet.inkSoft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .clayWell(radius: 22)
    }
}

// Mise en forme à la française (affichage uniquement)

private let french = Locale(identifier: "fr_FR")

private func fr(_ value: Double, digits: Int = 1) -> String {
    value.formatted(.number.precision(.fractionLength(digits)).locale(french))
}

private func euros(_ value: Double) -> String {
    value.formatted(.currency(code: "EUR").precision(.fractionLength(0)).locale(french))
}

private func percent(_ value: Double) -> String {
    value.formatted(.percent.precision(.fractionLength(0...1)).locale(french))
}

private func frDate(_ date: Date) -> String {
    date.formatted(.dateTime.day().month(.twoDigits).year().locale(french))
}
