//
//  Warming.swift
//  ClimatSolaire
//
//  Created by tplocal on 12/12/2026.
//

import Foundation

enum Warming {
    /// °c par decennie
    static func trendPerDecade( values: [YearVal]) -> Double? {
        guard values.count >= 2 else { return nil }
        let xs = values.map {
            Double($0.year)
        }
        let ys = values.map(\.value)
        let xm = xs.mean, ym = ys.mean
        let num = zip(xs, ys).reduce(0) {
            $0 + ($1.0 - xm) * ($1.1 - ym)
        }
        let den = xs.reduce(0) { $0 + ($1 - xm) * ($1 - xm)}
        
        guard den > 0 else { return nil}
        return num / den * 10
    }
    /// moyenne des 10 dernieres annee moin 10 premier
    static func decadeDifference( values: [YearVal]) -> Double? {
        guard values.count >= 20 else { return nil }
        
        let srt = values.sorted{ $0.year < $1.year }
        return srt.suffix(10).map(\.value).mean - srt.prefix(10).map(\.value).mean
    }
    
    static func declaration(placeName: String, values: [YearVal]) -> String? {
        guard let trend = trendPerDecade(values: values), let first = values.first else { return nil }
                let n = abs(trend).formatted(.number.precision(.fractionLength(2)).locale(Locale(identifier: "fr_FR")))
                return "À \(placeName), la température moyenne évolue de \(trend >= 0 ? "+" : "−")\(n) °C par décennie depuis \(first.year)."
    }
}
