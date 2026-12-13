//
//  GeocodingService.swift
//  ClimatSolaire
//
//  Created by tplocal on 12/12/2026.
//

import Foundation

struct GeocodingResult: Codable, Identifiable, Hashable, Sendable {
    let placeId: Int
    let displayName: String
    let lat: String          // Nominatim renvoie les coordonnées en text
    let lon: String
    var id: Int { placeId }
    
    enum CodingKeys: String, CodingKey {
        case placeId = "place_id", displayName = "display_name", lat, lon
    }
    func toPlace() -> Location? {
        guard let latit = Double(lat), let longe = Double(lon) else { return nil }
        let name = displayName.components(separatedBy: ", ").prefix(2).joined(separator: ", ")
        return Location(name: name, latitude: latit, longitude: longe)
    }
}

struct GeocodingService: Sendable {
    let client: HTTPClient
    init(client: HTTPClient = URLSessionClient()) {
        self.client = client
    }
    
    func search( query: String) async throws -> [GeocodingResult] {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.count >= 2 else { return []}
        var comp = URLComponents(string: "https://nominatim.openstreetmap.org/search")!
        comp.queryItems = [.init(name: "q", value: text), .init(name: "format", value: "json"), .init(name: "limit", value: "8"), .init(name: "accept-language", value: "fr")]
        var request = URLRequest(url: comp.url!)
        request.setValue(Constants.userAgent, forHTTPHeaderField: "User-Agent")
        return try JSONDecoder().decode([GeocodingResult].self, from: try await client.data(for: request))
        
    }
}
