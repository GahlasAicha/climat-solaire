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
    var selectedPlace: Location?
    var favorites: [Location] = [] {
        didSet { saveFavorites() }
    }

    private let favoritesKey = "favorites"

    init() {
        loadFavorites()
    }

    func isFavorite(_ place: Location) -> Bool {
        favorites.contains { samePlace($0, place) }
    }

    func addFavorite(_ place: Location) {
        guard !isFavorite(place) else { return }
        favorites.append(place)
    }

    func removeFavorite(_ place: Location) {
        favorites.removeAll { samePlace($0, place) }
    }

    func toggleFavorite(_ place: Location) {
        isFavorite(place) ? removeFavorite(place) : addFavorite(place)
    }

    // MARK: - Persistance (UserDefaults + JSON)

    private func saveFavorites() {
        guard let data = try? JSONEncoder().encode(favorites) else { return }
        UserDefaults.standard.set(data, forKey: favoritesKey)
    }

    private func loadFavorites() {
        guard let data = UserDefaults.standard.data(forKey: favoritesKey),
              let places = try? JSONDecoder().decode([Location].self, from: data)
        else { return }
        favorites = places
    }

    /// Deux lieux sont "les mêmes" s'ils sont à moins d'environ 100 m.
    private func samePlace(_ a: Location, _ b: Location) -> Bool {
        abs(a.latitude - b.latitude) < 0.001 && abs(a.longitude - b.longitude) < 0.001
    }
}
