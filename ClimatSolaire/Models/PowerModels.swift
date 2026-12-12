//
//  PowerModels.swift
//  ClimatSolaire
//
//  Created by tplocal on 12/12/2026.
//

import Foundation

struct PowerRespose: Codable, Sendable {
    let properties: Properties
    
    struct Properties: Codable, Sendable {
        // cle dinamique
        let parameter: [String: [String: Double]]
    }
    
}

struct YearVal: Identifiable, Equatable, Sendable {
    let year: Int
    let value: Double
    var id: Int { year} //id d'annee pour chaque ans
}

struct MonthVal: Equatable, Sendable {
    let year: Int
    let month: Int
    let value: Double
}
