//
//  HTTPClient.swift
//  ClimatSolaire
//
//  Created by tplocal on 05/12/2026.
//

import Foundation

/// Abstraction du réseau : permet d'injecter un faux client dans les tests.
protocol HTTPClient {
    func data(for request: URLRequest) async throws -> Data
}

/// Implémentation réelle, utilisée par l'application.
struct URLSessionClient: HTTPClient {
    func data(for request: URLRequest) async throws -> Data {
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return data
    }
}
