//
//  PlacesViewModel.swift
//  ClimatSolaire
//
//  Created by tplocal on 14/12/2026.
//

import Foundation
import Observation

@MainActor
@Observable
final class PlacesViewModel {

    /// Texte tapé par l'utilisateur.
    var query = ""

    private(set) var results: [GeocodingResult] = []
    private(set) var isSearching = false
    private(set) var errorMessage: String?

    private let service: GeocodingService
    private var lastRequest: Date?

    init(service: GeocodingService = GeocodingService()) {
        self.service = service
    }

    /// Lance la recherche (seulement quand on valide, jamais à chaque frappe : règle Nominatim §2.1).
    func search() async {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.count >= 2 else {
            errorMessage = "Tapez au moins 2 lettres."
            return
        }

        isSearching = true
        errorMessage = nil
        defer { isSearching = false }

        // Nominatim : 1 requête par seconde au maximum.
        if let last = lastRequest {
            let wait = 1 - Date().timeIntervalSince(last)
            if wait > 0 { try? await Task.sleep(for: .seconds(wait)) }
        }
        lastRequest = .now

        do {
            results = try await service.search(query: text)
            if results.isEmpty { errorMessage = "Aucun lieu trouvé pour « \(text) »." }
        } catch {
            results = []
            errorMessage = AppError.from(error: error).errorDescription
        }
    }
}
