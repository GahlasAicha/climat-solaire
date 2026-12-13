//
//  Solar.swift
//  ClimatSolaire
//
//  Created by tplocal on 13/12/2026.
//

import Foundation

struct MonthlyProduction: Identifiable, Equatable, Sendable {
    let month: Int
    let kWh: Double
    var id: Int { month }
}

enum Solar {
    static let daysInMonth = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
    static func monthlyClimatology( values: [MonthVal]) -> [Int: Double] {
        Dictionary(grouping: values, by: \.month).mapValues { $0.map(\.value).mean }
    }
    
    static func peakPower(surfaceM2: Double, moduleEfficiency: Double) -> Double {
            surfaceM2 * moduleEfficiency
        }
    static func monthlyproduction( dailyIrradiance: [ Int: Double], peakWc: Double, performanceRatio: Double, tiltFactor: Double) -> [MonthlyProduction]{
        (1...12).map {
            m in MonthlyProduction(month: m, kWh: (dailyIrradiance[m] ?? 0)*Double(daysInMonth[m - 1])*peakWc*performanceRatio*tiltFactor )
        }
    }
    
    static func annualTotal( months: [MonthlyProduction]) -> Double {
        months.reduce(0) { $0 + $1.kWh }
    }
}
