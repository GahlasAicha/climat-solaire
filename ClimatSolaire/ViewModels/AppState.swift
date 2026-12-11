//
//  AppState.swift
//  ClimatSolaire
//
//  Created by tplocal on 05/12/2026.
//

import Foundation
import Observation

/// État global partagé : lieu choisi + favoris.
@Observable
final class AppState {
    var selectedPlace: Place?
    var favorites: [Place] = [] {
        didSet { saveFavorites() }
    }

    private let favoritesKey = "favorites"

    init() {
        loadFavorites()
    }

    func isFavorite(_ place: Place) -> Bool {
        favorites.contains { samePlace($0, place) }
    }

    func addFavorite(_ place: Place) {
        guard !isFavorite(place) else { return }
        favorites.append(place)
    }

    func removeFavorite(_ place: Place) {
        favorites.removeAll { samePlace($0, place) }
    }

    func toggleFavorite(_ place: Place) {
        isFavorite(place) ? removeFavorite(place) : addFavorite(place)
    }

    // MARK: - Persistance (UserDefaults + JSON)

    private func saveFavorites() {
        guard let data = try? JSONEncoder().encode(favorites) else { return }
        UserDefaults.standard.set(data, forKey: favoritesKey)
    }

    private func loadFavorites() {
        guard let data = UserDefaults.standard.data(forKey: favoritesKey),
              let places = try? JSONDecoder().decode([Place].self, from: data)
        else { return }
        favorites = places
    }

    /// Deux lieux sont "les mêmes" s'ils sont à moins d'environ 100 m.
    private func samePlace(_ a: Place, _ b: Place) -> Bool {
        abs(a.latitude - b.latitude) < 0.001 && abs(a.longitude - b.longitude) < 0.001
    }
}
