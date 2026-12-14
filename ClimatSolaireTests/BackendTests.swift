//
//  BackendTests.swift
//  ClimatSolaireTests
//
//  Created by tplocal on 13/12/2026.
//


import Testing
import Foundation
@testable import ClimatSolaire

struct CalculTests {
    @Test func trendOnPerfectLine() {
        let v = (1981...2000).map { YearVal(year: $0, value: 10 + 0.04 * Double($0 - 1981)) }
        #expect(abs(Warming.trendPerDecade(values: v)! - 0.4) < 1e-9)
    }

    @Test func annualValuesIgnoreMonthsAndMissing() {
        let raw = ["198101": 3.0, "198113": 10.5, "198213": -999.0, "198313": 11.0]
        #expect(PowerParsing.annualValues(raw: raw) == [YearVal(year: 1981, value: 10.5), YearVal(year: 1983, value: 11)])
    }

    @Test func annualProductionByHand() {          // 3 × 365 × 0,8 = 876
        let irr = Dictionary(uniqueKeysWithValues: (1...12).map { ($0, 3.0) })
        let m = Solar.monthlyproduction(dailyIrradiance: irr, peakWc: 1, performanceRatio: 0.8, tiltFactor: 1)
        #expect(abs(Solar.annualTotal(months: m) - 876) < 1e-9)
    }

    @Test func frenchDecimal() {
        #expect(CREParsing.parseDecimal(text: "0,1952") == 0.1952)
        #expect(Double("0,1952") == nil)            // le piège
    }

    @Test func currentTariffPicksLatestOpen() {
        let d = { CREParsing.parseDate(text: $0)! }
        let rows = [TariffRow(start: d("2023-01-01"), end: d("2023-12-31"), pricePerKWh: 0.20),
                    TariffRow(start: d("2024-01-01"), end: nil, pricePerKWh: 0.19)]
        #expect(CREParsing.currenttariff(rows: rows, at: d("2024-06-01"))?.pricePerKWh == 0.19)
    }

    @Test func paybackSimpleCase() {               // 200 €/an pour 1000 € → 5 ans
        let r = ROI.simulate(inp: ROIInputs(annualProductionKWh: 1000, installationCost: 1000,
                                            selfConsumptionRate: 1, electricityPrice: 0.20, feedInTariff: 0,
                                            annualPriceInflation: 0, annualDegradation: 0))
        #expect(abs(r.paybackYears! - 5) < 1e-9)
    }

    @Test func pricingInterpolates() {
        #expect(abs(Pricing.installationCost(kWc: 3) - 7_500) < 1e-9)
    }

    @Test func boundingBoxNarrowsInLongitudeUnitsAtHighLatitude() {
        let b = Geo.boundingBox(latitude: 60, longitude: 0, radiusKm: 50)
        #expect(abs(b.east - 2 * (b.north - 60)) < 1e-9)       // cos 60° = 0,5
    }

    @Test func chunks() {
        let cal = Calendar.utcGregorian
        let s = cal.date(from: DateComponents(year: 2026, month: 7, day: 1))!
        let e = cal.date(from: DateComponents(year: 2026, month: 7, day: 12))!
        #expect(FirmsParsing.chunks(from: s, to: e, maxDays: 5).map(\.days) == [5, 5, 2])
    }

    @Test func csvAndStats() throws {
        let csv = """
        latitude,longitude,bright_ti4,acq_date,confidence,frp
        44.1,-1.2,330.5,2026-07-14,n,12.5
        44.2,-1.3,340.0,2026-07-14,h,30.0
        44.3,-1.1,320.0,2026-07-15,l,5.0
        """
        let s = FirmsParsing.stats(d: try FirmsParsing.detections(fromCSV: csv))
        #expect(s.count == 3 && s.busiestDay == BusiestDay(date: "2026-07-14", count: 2) && s.maxFRP == 30)
    }

    @Test func invalidKeyDetected() {
        #expect(throws: AppError.missingAPIKEY) { try FirmsParsing.detections(fromCSV: "Invalid MAP_KEY") }
    }
}

@MainActor
struct WarmingViewModelTests {
    @Test func loadsFromMockClient() async {
        let service = NASAPowerService(client: MockHTTPClient(result: .success(Data(powerJSON.utf8))), cache: nil)
        let vm = WarmingViewModel(service: service, lastCompletYear: 2022)
        await vm.load(for: Location(name: "Orléans", latitude: 47.9, longitude: 1.9))
        guard case .loaded(let d) = vm.state else { Issue.record("attendu .loaded"); return }
        #expect(d.years.map(\.year) == [2020, 2021])           // 2022 = -999 ignoré
    }

    @Test func networkErrorBecomesFailed() async {
        let service = NASAPowerService(client: MockHTTPClient(result: .failure(URLError(.notConnectedToInternet))), cache: nil)
        let vm = WarmingViewModel(service: service, lastCompletYear: 2022)
        await vm.load(for: Location(name: "X", latitude: 0, longitude: 0))
        guard case .failed(let e) = vm.state else { Issue.record("attendu .failed"); return }
        #expect(e == .network)
    }
}
