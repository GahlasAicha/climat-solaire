//
//  SolarViewModel.swift
//  ClimatSolaire
//
//  Created by tplocal on 13/12/2026.
//

import Foundation
import Observation

// affichage de l'ecran
struct SolarData {
    let months: [MonthlyProduction]   // production de chaque mois (kWh)
    let annualKWh: Double             // total sur l'année
    let peakKWc: Double               // puissance utilisée pour le calcul
}
@MainActor
@Observable

final class SolarViewModel {
    /// L'utilisateur décrit son installation par la puissance OU par la surface .
        enum InputMode: String, CaseIterable, Identifiable {
            case power = "Puissance (kWc)"
            case surface = "Surface (m²)"
            var id: String { rawValue }
        }

        var inputMode: InputMode = .power { didSet { recompute() } }
        var peakKWcInput: Double = 3      { didSet { recompute() } }
        var surfaceInput: Double = 15     { didSet { recompute() } }

        private(set) var state: LoadStateapp<SolarData> = .idle
        private(set) var showCacheToast = false

        /// Rayonnement moyen reçu au sol par jour, pour chaque mois (kWh/m²/jour).
        private var irradiance: [Int: Double] = [:]
        private let service: NASAPowerService

        init(service: NASAPowerService) {
            self.service = service
        }

        /// Puissance crête : saisie directement, ou déduite de la surface (surface × rendement du module).
        var peakKWc: Double {
            inputMode == .power
                ? peakKWcInput
                : Solar.peakPower(surfaceM2: surfaceInput, moduleEfficiency: Constants.moduleEfficiency)
        }

        /// Télécharge l'ensoleillement du lieu (moyenne des 10 dernières années complètes).
        func load(for place: Location?) async {
            guard let place else { state = .idle; return }
            state = .loading
            do {
                let lastYear = Calendar.current.component(.year, from: .now) - 1
                let result = try await service.monthly(parameter: "ALLSKY_SFC_SW_DWN",
                                                       latitude: place.latitude, longitude: place.longitude,
                                                       startYear: lastYear - 9, endYear: lastYear)
                irradiance = Solar.monthlyClimatology(values: PowerParsing.monthlyValues(raw: result.value))
                guard !irradiance.isEmpty else { throw AppError.noData }
                recompute()
                if result.formCache { await flashCacheToast() }
            } catch {
                let e = AppError.from(error: error)
                if e != .cancelled { state = .failed(e) }
            }
        }

        /// Recalcule la production quand l'utilisateur change la puissance ou la surface (sans réseau).
        private func recompute() {
            guard !irradiance.isEmpty else { return }
            let months = Solar.monthlyproduction(dailyIrradiance: irradiance,
                                                 peakWc: peakKWc,
                                                 performanceRatio: Constants.performanceRatio,
                                                 tiltFactor: Constants.tiltCorrectionFactor)
            state = .loaded(SolarData(months: months, annualKWh: Solar.annualTotal(months: months), peakKWc: peakKWc))
        }

        private func flashCacheToast() async {
            showCacheToast = true
            try? await Task.sleep(for: .seconds(1.5))
            showCacheToast = false
        }
    }
    

