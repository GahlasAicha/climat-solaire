//
//  Pricing.swift
//  ClimatSolaire
//
//  Created by tplocal on 13/12/2026.
//

import Foundation

enum Pricing {
    static let table: [(kWc: Double, price: Double)] = [(3, 7_500)]
    
    static func installationCost(kWc: Double, table: [(kWc: Double, price: Double)] = Pricing.table) -> Double {
            let t = table.sorted { $0.kWc < $1.kWc }
            guard let first = t.first, let last = t.last else { return kWc * Constants.installationPricePerKWc }
            if kWc <= first.kWc { return first.price / first.kWc * kWc }
            if kWc >= last.kWc { return last.price / last.kWc * kWc }
            let i = t.lastIndex { $0.kWc <= kWc }!
            let (a, b) = (t[i], t[i + 1])
            return a.price + (b.price - a.price) * (kWc - a.kWc) / (b.kWc - a.kWc)
        }
}
