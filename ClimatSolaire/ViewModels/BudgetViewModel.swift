//
//  BudgetViewModel.swift
//  ClimatSolaire
//
//  Created by tplocal on 14/12/2026.
//

import Foundation
import Observation

/// Ce que l'écran Budget affiche.
struct BudgetData {
    let result: ROIResult     // temps de retour, gain de la 1re année, gains cumulés
    let inputs: ROIInputs     // les hypothèses utilisées (pour les afficher)
    let tariffStart: Date     // date d'entrée en vigueur du tarif CRE
}

@MainActor
@Observable
final class BudgetViewModel {

    // MARK: - Hypothèses modifiables par l'utilisateur (§6)

    /// Coût du devis. `nil` = prix de référence calculé à partir de la puissance (Pricing).
    var customCost: Double?
    /// Part de la production consommée sur place (0 à 1).
    var selfConsumption: Double = Constants.defaultSelfConsumption
    /// Hausse annuelle du prix de l'électricité (0,02 = 2 % par an).
    var priceInflation: Double = Constants.defaultElectricityInflation

    //  Données

    private(set) var tariff: TariffRow?        // prix de l'électricité en vigueur (CRE)
    private(set) var priceError: AppError?

    private let cre: CREService
    private let solar: SolarViewModel          // le même view model que l'écran Soleil

    init(cre: CREService, solar: SolarViewModel) {
        self.cre = cre
        self.solar = solar
    }

    /// Prix de référence de l'installation pour la puissance choisie sur l'écran Soleil.
    var referenceCost: Double {
        Pricing.installationCost(kWc: solar.peakKWc)
    }

    /// Coût utilisé : celui du devis s'il a été saisi, sinon le prix de référence.
    var installationCost: Double {
        get { customCost ?? referenceCost }
        set { customCost = newValue }
    }

    // État de l'écran (recalculé automatiquement)

    var state: LoadStateapp<BudgetData> {
        if let priceError { return .failed(priceError) }
        guard let tariff else { return .loading }

        switch solar.state {
        case .idle:              return .idle
        case .loading:           return .loading
        case .failed(let error): return .failed(error)
        case .loaded(let production):
            let inputs = ROIInputs(annualProductionKWh: production.annualKWh,
                                   installationCost: installationCost,
                                   selfConsumptionRate: selfConsumption,
                                   electricityPrice: tariff.pricePerKWh,
                                   feedInTariff: Constants.feedInTariff,
                                   annualPriceInflation: priceInflation,
                                   annualDegradation: Constants.annualDegradation)
            return .loaded(BudgetData(result: ROI.simulate(inp: inputs),
                                      inputs: inputs,
                                      tariffStart: tariff.start))
        }
    }

    // Chargement du prix de l'électricité (CRE)

    func loadPrice() async {
        guard tariff == nil else { return }      // déjà chargé : pas besoin de refaire l'appel
        priceError = nil
        do {
            let rows = try await cre.allRows()
            guard let current = CREParsing.currenttariff(rows: rows, at: .now) else { throw AppError.noData }
            tariff = current
        } catch {
            let e = AppError.from(error: error)
            if e != .cancelled { priceError = e }
        }
    }

    /// Bouton « Réessayer ».
    func retry(place: Location?) async {
        tariff = nil
        await loadPrice()
        await solar.load(for: place)
    }

    /// Bouton « Revenir au prix de référence ».
    func resetCost() {
        customCost = nil
    }
}
