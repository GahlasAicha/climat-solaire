//
//  ROI.swift
//  ClimatSolaire
//
//  Created by tplocal on 13/12/2026.
//

import Foundation

struct ROIInputs: Sendable {
    var annualProductionKWh: Double
    var installationCost: Double
    var selfConsumptionRate: Double      // 0...1
    var electricityPrice: Double         // €/kWh
    var feedInTariff: Double             // €/kWh
    var annualPriceInflation: Double
    var annualDegradation: Double
    var horizonYears: Int = Constants.simulationYears
}

struct ROIResult: Equatable, Sendable {
    let paybackYears: Double?
    let firstYearGain: Double
    let cumulativeGains: [Double]
}

enum ROI {
    static func gain(year n: Int, inputs i: ROIInputs) -> Double {
        let produced = i.annualProductionKWh * pow(1 - i.annualDegradation, Double(n))
        let rate = min(max(i.selfConsumptionRate, 0), 1)
        let price = i.electricityPrice * pow(1 + i.annualPriceInflation, Double(n))
        return produced * (rate * price + (1 - rate) * i.feedInTariff)
        }
    static func simulate( inp: ROIInputs) -> ROIResult {
        var cumulative: [Double] = [], total = 0.0
        var payback: Double? = inp.installationCost <= 0 ? 0 : nil
        for n in 0..<inp.horizonYears {
            let g = gain(year: n, inputs: inp), before = total
                        total += g
            cumulative.append(total)
            if payback == nil, total >= inp.installationCost, g > 0 {
                payback = Double(n) + (inp.installationCost - before) / g
            }
        }
        return ROIResult(paybackYears: payback, firstYearGain: gain(year: 0, inputs: inp), cumulativeGains: cumulative)
    }
}
