//
//  Geo.swift
//  ClimatSolaire
//
//  Created by tplocal on 13/12/2026.
//

import Foundation

struct BoundingBox: Equatable, Sendable {
    let west, south, east, north: Double
    var apiString: String { String(format: "%.4f,%.4f,%.4f,%.4f", west, south, east, north) }
}

enum Geo {
    static func boundingBox(latitude: Double, longitude: Double, radiusKm: Double) -> BoundingBox {
            let dLat = radiusKm / 111.0
            let dLon = radiusKm / (111.0 * max(cos(latitude * .pi / 180), 0.01))
            return BoundingBox(west: max(longitude - dLon, -180), south: max(latitude - dLat, -90),east: min(longitude + dLon, 180), north: min(latitude + dLat, 90))
        }
}
