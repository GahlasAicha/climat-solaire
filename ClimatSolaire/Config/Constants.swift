//
//  Constants.swift
//  ClimatSolaire
//
//  Created by tplocal on 12/12/2026.
//


import Foundation

enum Constants {
    // Jeu de données CRE (tarifs réglementés de l'électricité, option Base) sur data.gouv.fr
    static let creResourceID = "c13d05e5-9e55-4d03-bf7e-042a2ade7e49"

    // Production solaire
    /// Ratio de performance : pertes onduleur, câbles, température, poussière.
    static let performanceRatio = 0.80
    /// Rendement d'un module : 1 m² de panneau ≈ 0,20 kWc.
    static let moduleEfficiency = 0.20
    /// NASA POWER donne l'irradiation sur surface HORIZONTALE : un toit incliné reçoit plus.
    /// Hypothèse à valider en comparant avec PVGIS.
    static let tiltCorrectionFactor = 1.10
    /// Perte de production des panneaux par an.
    static let annualDegradation = 0.005

    // Économie
    /// Prix moyen constaté en 2026 pour une installation résidentielle
    static let installationPricePerKWc = 2_500.0
    /// Rachat du surplus : 1,1 c€/kWh, tarif unique EDF OA depuis l'arrêté du 1er juin 2026 (avant : 0,04 €/kWh).
    static let feedInTariff = 0.011
    static let defaultSelfConsumption = 0.5
    static let defaultElectricityInflation = 0.02
    static let simulationYears = 30
    static let creReferencePowerKVA = 6

    // Réseau
    static let userAgent = "ClimatSolaire-M2Orleans/1.0 (https://github.com/GahlasAicha/climat-solaire.git)"
}
