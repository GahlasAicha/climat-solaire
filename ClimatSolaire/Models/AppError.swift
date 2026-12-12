//
//  AppError.swift
//  ClimatSolaire
//
//  Created by tplocal on 12/12/2026.
//

import Foundation

enum AppError: Equatable, LocalizedError, Sendable {
    
    case network
    case decodin
    case noData
    case missingAPIKEY
    case cancelled
    
    var errorDescription: String? {
        switch self {
        
        case .decodin:
            "Donnees ilisible"
        case .missingAPIKEY:
            "Cle NASA FRIMS absente ou invalide"
        case .network:
            "Conexion impossible"
        case .noData:
            "Aucune donnees disponible"
        case .cancelled:
            "Operation annulee"
        }
    }
    
    // erreur lisible par l'utilisateur
    static func from( error: Error) -> AppError {
        if let e = error as? AppError { return e}
        if error is CancellationError { return .cancelled}
        if error is DecodingError { return .decodin}
        if let u = error as? URLError { return u.code == .cancelled ? .cancelled : .network}
        return .network
        
    }
}
