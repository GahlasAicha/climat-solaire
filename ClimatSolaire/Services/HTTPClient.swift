//
//  HTTPClient.swift
//  ClimatSolaire
//
//  Created by tplocal on 05/12/2026.
//

import Foundation

/// Abstraction du réseau : permet d'injecter un faux client dans les tests.
protocol HTTPClient: Sendable {
    func data(for request: URLRequest) async throws -> Data
}

/// Implémentation réelle, utilisée par l'application.
struct URLSessionClient: HTTPClient {
    var session: URLSession = .shared
    func data(for request: URLRequest) async throws -> Data {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode) else {
            throw AppError.network
        }
        return data
    }
}
