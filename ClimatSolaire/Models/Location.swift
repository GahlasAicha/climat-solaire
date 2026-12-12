//
//  Place.swift
//  ClimatSolaire
//
//  Created by tplocal on 05/12/2026.
//

import Foundation
import CoreLocation

/// Un lieu choisi par l'utilisateur "recherche, appui long sur la carte, GPS ou favori".
struct Location: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var latitude: Double
    var longitude: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
