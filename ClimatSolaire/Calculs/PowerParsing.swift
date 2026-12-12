//
//  PowerParsing.swift
//  ClimatSolaire
//
//  Created by tplocal on 12/12/2026.
//

import Foundation

enum PowerParsing {
    static func isValid(val:Double) -> Bool { val > -900 }
    // recuperer les moyennes annuelles
    static func annualValues( raw:[String: Double]) -> [YearVal] {
        raw.compactMap {
            key, val in guard key.count == 6, key.hasSuffix("13"), isValid(val: val), let year = Int(key.prefix(4)) else {
                return nil
            }
            return YearVal(year: year, value: val)
        }.sorted {$0.year < $1.year}
    }
    // vleurs monsuelles
    static func monthlyValues( raw:[String: Double]) -> [MonthVal] {
        raw.compactMap {key, val in guard key.count == 6, isValid(val: val), let year = Int(key.prefix(4)), let month = Int(key.suffix(2)), (1...12).contains(month) else {
            return nil
            }
            return MonthVal(year: year, month: month, value: val)
        }.sorted { ($0.year, $0.month) < ($1.year, $1.month) }
    }
}
/// propriete mean sur Double
extension Array where Element == Double {
    var mean: Double { isEmpty ? 0 : reduce(0,+) / Double(count)}
}
