//
//  NASAPowerService.swift
//  ClimatSolaire
//
//  Created by tplocal on 12/12/2026.
//

import Foundation

struct PowerResult: Sendable {
    let value: [String: Double]
    let formCache: Bool
    
}

struct NASAPowerService: Sendable {
    let client: HTTPClient
    let cache: ResposeCache?
    
    init(client: HTTPClient, cache: ResposeCache? = ResposeCache()) {
        self.client = client
        self.cache = cache
    }
    
    static func makeRequest(parameter: String,latitude: Double,longitude: Double,startYear: Int, endYear: Int) -> URLRequest {
        
        var comp = URLComponents(string: "https://power.larc.nasa.gov/api/temporal/monthly/point")!
        comp.queryItems = [
            .init(name: "parameters", value: parameter),
            .init(name: "community", value: "RE"),
            .init(name: "latitude", value: String(format: "%.2f", latitude)),
            .init(name: "longitude", value: String(format: "%.2f", longitude)),
            .init(name: "start", value: String(startYear)),
            .init(name: "end", value: String(endYear)),
            .init(name: "format", value: "JSON"),
        ]
        return URLRequest(url: comp.url!)
    }
    
    static func decode(_ data: Data, parameter: String) throws -> [String: Double]{
        let response = try JSONDecoder().decode(PowerRespose.self, from: data)
        guard let values = response.properties.parameter[parameter], !values.isEmpty
            else { throw AppError.noData }
        return values
        
    }
    func monthly(parameter: String, latitude: Double, longitude: Double,startYear: Int, endYear: Int ) async throws -> PowerResult {
        let request = Self.makeRequest(parameter: parameter, latitude: latitude, longitude: longitude, startYear: startYear, endYear: endYear)
        let key = request.url!.absoluteString
        
        // verification de cache
        if let cached = cache?.read(key: key), let value = try? Self.decode(cached, parameter: parameter) {
            return PowerResult(value: value, formCache: true)
        }
        // appel de reseu
        let data = try await client.data(for: request)
        let value = try Self.decode(data, parameter: parameter)
        cache?.write(data, key: key)
        return PowerResult(value: value, formCache: false)
    }
    
}
