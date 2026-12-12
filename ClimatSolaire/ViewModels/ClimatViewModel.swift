//
//  ClimatViewModel.swift
//  ClimatSolaire
//
//  Created by tplocal on 11/12/2026.
//

import Foundation
import Observation

struct ClimatDisplay{
    
    struct Year: Identifiable {
        let year :Int
        let celsius : Double
        var id: Int { year }
    }
    
    let years: [Year]             // de 1981 à la dernière année complète
    let totalWarming: Double     // réchauffement depuis 1981, en °C
    let trendPerDecade: Double   // pente de la droite de tendance, en °C par décennie
    let firstVsLastDecade: Double // moyenne des 10 dernières années
    var firstYear: Int { years.first?.year ?? 1981 }
    var lastYear: Int  { years.last?.year ?? 1981 }
    var coldest: Double { years.map(\.celsius).min() ?? 0 }
    var warmest: Double { years.map(\.celsius).max() ?? 0 }
    }

    //@MainActor
    @Observable
final  class ClimatViewModel {
    var state: LoadState<ClimatDisplay> = .noPlace
    
    var showCacheToast = false
    
    // dernier lieu demander
    private var lastPlace: Place?
    
    // charge les temperatures du lieu choisi
    func load(for place : Place?) async {
        lastPlace = place
        guard let place else {
            state = .noPlace
            return
        }
        
        state = .loading
        do {
            let (display, fromCache) = try await fetchData (for: place)
            state = .loaded(display)
            if fromCache { await flashCacheToast()}
        } catch {
            state = .failed("ompossible de recuperer les temperatures de la NASA. verfifiez votre connexion puis reessayez .")
        }
    }
    
    // bouton reeasseyez
    func retry()
}
    


}
