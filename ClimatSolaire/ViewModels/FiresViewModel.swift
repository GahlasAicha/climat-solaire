//
//  FiresViewModel.swift
//  ClimatSolaire
//  les feux detectes par satellite autour du lieu 
//  Created by tplocal on 14/12/2026.
//

import Foundation
import Observation

/// Ce que l'écran Feux affiche.
struct FireData {
    let detections: [FireDetection]   // chaque pixel chaud détecté
    let stats: FireStats              // nombre, jour le plus actif, FRP maximale
    let box: BoundingBox              // le rectangle interrogé
    let source: String                // capteur / version des données utilisés
}

@MainActor
@Observable
final class FiresViewModel {

    // Choix de l'utilisateur (un lieu ET un intervalle de temps)

    var startDate: Date = Calendar.current.date(byAdding: .day, value: -10, to: .now)!
    var endDate: Date = .now
    var radiusKm: Double = 50

    /// Période maximale autorisée (pour respecter le quota de FIRMS).
    static let maxDays = 92

    private(set) var state: LoadStateapp<FireData> = .idle
    private let service: FirmsService

    init(service: FirmsService = FirmsService()) {
        self.service = service
    }

    /// Nombre de jours choisis.
    var dayCount: Int {
        (Calendar.current.dateComponents([.day], from: startDate, to: endDate).day ?? 0) + 1
    }

    /// Données « quasi temps réel » (NRT) pour les 2 derniers mois, archive (SP) avant.
    var source: String {
        let twoMonthsAgo = Calendar.current.date(byAdding: .day, value: -60, to: .now)!
        return startDate >= twoMonthsAgo ? "VIIRS_SNPP_NRT" : "VIIRS_SNPP_SP"
    }

    /// Télécharge les détections autour du lieu, sur la période choisie.
    func load(for place: Location?) async {
        guard let place else { state = .idle; return }
        guard dayCount <= Self.maxDays, startDate <= endDate else {
            state = .failed(.noData)
            return
        }

        state = .loading
        do {
            let box = Geo.boundingBox(latitude: place.latitude, longitude: place.longitude, radiusKm: radiusKm)
            let detections = try await service.detections(in: box, source: source, from: startDate, to: endDate)
            state = .loaded(FireData(detections: detections,
                                     stats: FirmsParsing.stats(d: detections),
                                     box: box,
                                     source: source))
        } catch {
            let e = AppError.from(error: error)
            if e != .cancelled { state = .failed(e) }
        }
    }
}
