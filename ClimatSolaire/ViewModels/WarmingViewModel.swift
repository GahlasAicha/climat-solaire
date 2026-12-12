//
//  WarmingViewModel.swift
//  ClimatSolaire
//
//  Created by tplocal on 12/12/2026.
//

import Foundation

struct WarmingData {
    let years: [YearVal]
        let trendPerDecade: Double?
        let decadeDifference: Double?
        let sentence: String
}

@MainActor
@Observable
final class WarmingViewModel {
    private(set) var state: LoadStateapp<WarmingData> = .idle
    private(set) var showCacheToast = false
    
    private let service: NASAPowerService
    private let lastCompletYear: Int
    
    init(service: NASAPowerService, lastCompletYear: Int = Calendar.current.component(.year, from: .now) - 1) {
        
        self.service = service
        self.lastCompletYear = lastCompletYear
    }
    
    func load( for place: Location?) async {
        guard let place else { state = .idle; return }
                state = .loading
                do {
                    let result = try await service.monthly(parameter: "T2M", latitude: place.latitude,longitude: place.longitude, startYear: 1981, endYear: lastCompletYear)
                    let years = PowerParsing.annualValues(raw: result.value)
                    guard !years.isEmpty else { throw AppError.noData }
                    state = .loaded(WarmingData(
                        years: years, trendPerDecade: Warming.trendPerDecade(values: years), decadeDifference: Warming.decadeDifference(values: years),
                        sentence: Warming.declaration(placeName: place.name, values: years) ?? ""))
                    if result.formCache { await flashCacheToast()}
                } catch {
                    let e = AppError.from(error: error)
                    if e != .cancelled { state = .failed(e) }     // annulation : on n'affiche rien
                }
    }
    
    private func flashCacheToast() async {
        showCacheToast = true
        try? await Task.sleep(for: .seconds(1.5))
        showCacheToast = false
        
    }
    
}
