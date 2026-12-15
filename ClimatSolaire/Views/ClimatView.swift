//
//  ClimatView.swift
//  ClimatSolaire
//
//  Created by tplocal on 14/12/2026.
//


import SwiftUI
import Charts

struct ClimatView: View {
    @Environment(AppState.self) private var appState
    @State private var viewModel = WarmingViewModel(service: NASAPowerService(client: URLSessionClient()))
    @State private var mode: DisplayMode = .chart
    var onChoosePlace: () -> Void = {}

    /// Les deux affichages demandés : graphique ou une carte par année.
    enum DisplayMode: String, CaseIterable, Identifiable {
        case chart = "Graphique"
        case cards = "Année par année"
        var id: String { rawValue }
    }

    var body: some View {
        ScrollView {
            GaletStateView(state: viewModel.state.galet(hasPlace: appState.selectedPlace != nil),
                           onRetry: { Task { await viewModel.load(for: appState.selectedPlace) } },
                           onChoosePlace: onChoosePlace) { data in
                content(data)
            }
            .padding(GaletMetrics.screenPadding)
        }
        .refreshable { await viewModel.load(for: appState.selectedPlace) }   // tirer pour rafraîchir (chap. 10)
        .cacheToast(isShown: viewModel.showCacheToast)
        // Recharge automatiquement quand le lieu change
        .task(id: appState.selectedPlace) {
            await viewModel.load(for: appState.selectedPlace)
        }
    }

    //  Contenu quand les données sont prêtes

    private func content(_ data: WarmingData) -> some View {
        VStack(spacing: GaletMetrics.stackSpacing) {
            heroCard(data)

            ClaySegmentedControl(options: DisplayMode.allCases, selection: $mode) { $0.rawValue }

            switch mode {
            case .chart: chartCard(data)
            case .cards: yearGrid(data)
            }

            Text("Source : NASA POWER, température à 2 m (T2M), moyennes annuelles \(data.firstYearText)–\(data.lastYearText).")
                .font(.galetCaption)
                .foregroundStyle(Galet.inkMuted)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// Grande carte pêche : la réponse à « de combien ? »
    private func heroCard(_ data: WarmingData) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("DEPUIS \(data.firstYearText)")
                .font(.galetCaption).foregroundStyle(Galet.heatInkSoft)
            Text(data.trendText)
                .font(.galet(56, .black)).foregroundStyle(Galet.heatInk)
                .lineLimit(1).minimumScaleFactor(0.6)
            Text("par décennie (pente de la droite de tendance)")
                .font(.galetBody).foregroundStyle(Galet.heatInkSoft)
            if !data.sentence.isEmpty {
                Text(data.sentence)
                    .font(.galetBody).foregroundStyle(Galet.heatInk)
            }
            if let diff = data.decadeDifference {
                Text("Écart entre les 10 dernières et les 10 premières années : \(signed(diff)) °C")
                    .font(.galetCaption).foregroundStyle(Galet.heatInkSoft)
                    .padding(10)
                    .clayWell(Color(hex: "F7C2A6"), radius: 14)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .accessibilityElement(children: .combine)   // VoiceOver lit la carte en une phrase
        .overlay(alignment: .topTrailing) { ClaySphere.sun(56).padding(16) }
        .clay(Galet.heat, radius: GaletMetrics.heroRadius, elevation: 1.2)
    }

    /// Graphique : un point coloré par année + une ligne qui les relie.
    private func chartCard(_ data: WarmingData) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Température moyenne de chaque année (°C)")
                .font(.galetCaption).foregroundStyle(Galet.inkMuted)
            Chart(data.years) { y in
                LineMark(x: .value("Année", y.year), y: .value("Température", y.value))
                    .foregroundStyle(Galet.inkMuted.opacity(0.35))
                    .accessibilityHidden(true)                       // la ligne n'apporte rien de plus à VoiceOver
                PointMark(x: .value("Année", y.year), y: .value("Température", y.value))
                    .foregroundStyle(by: .value("Température", y.value))
                    .symbolSize(60)
                    .accessibilityLabel(String(y.year))             // « 1995 »
                    .accessibilityValue("\(fr(y.value)) degrés")    // « 11,2 degrés »
            }
            .chartForegroundStyleScale(range: Gradient(colors: Galet.temperatureScale))
            .chartLegend(.hidden)
            .chartYScale(domain: .automatic(includesZero: false))
            .chartXScale(domain: (data.years.first?.year ?? 1981)...(data.years.last?.year ?? 2025))
            .chartXAxis {
                AxisMarks(values: .stride(by: 10)) { value in
                    AxisGridLine()
                    AxisValueLabel { if let year = value.as(Int.self) { Text(String(year)) } }
                }
            }
            .frame(height: 220)
        }
        .padding(16)
        .clay()
    }

    /// Cartes : une par année, plusieurs par ligne selon la largeur de l'écran.
    private func yearGrid(_ data: WarmingData) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 10)], spacing: 10) {
            ForEach(Array(data.years.reversed())) { y in
                VStack(spacing: 4) {
                    Circle().fill(data.color(for: y)).frame(width: 14, height: 14)
                    Text(String(y.year)).font(.galet(11, .heavy)).foregroundStyle(Galet.inkMuted)
                    Text("\(fr(y.value))°").font(.galet(15, .black)).foregroundStyle(Galet.ink)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .clay(radius: 18, elevation: 0.6)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

//  Mise en forme (affichage uniquement, aucun calcul métier)

/// Nombre à la française : 12,5
private func fr(_ value: Double, digits: Int = 1) -> String {
    value.formatted(.number.precision(.fractionLength(digits)).locale(Locale(identifier: "fr_FR")))
}

/// Nombre avec son signe : +0,39 / −0,12
private func signed(_ value: Double, digits: Int = 2) -> String {
    (value >= 0 ? "+" : "−") + fr(abs(value), digits: digits)
}

private extension WarmingData {
    var firstYearText: String { years.first.map { String($0.year) } ?? "" }
    var lastYearText: String  { years.last.map { String($0.year) } ?? "" }
    var trendText: String     { trendPerDecade.map { "\(signed($0)) °C" } ?? "—" }

    /// Couleur d'une année : bleu (la plus froide) → orange (la plus chaude).
    func color(for year: YearVal) -> Color {
        let values = years.map(\.value)
        guard let low = values.min(), let high = values.max(), high > low else { return Galet.temperatureColor(0.5) }
        return Galet.temperatureColor((year.value - low) / (high - low))
    }
}

#Preview {
    ClimatView().environment(AppState())
}
