//
//  FiresViewModelTests.swift
//  ClimatSolaireTests
//
//  Created by tplocal on 14/12/2026.
//

import Testing
import Foundation
@testable import ClimatSolaire

/// Faux CSV FIRMS : 3 détections, dont 2 le 14 juillet.
private let firmsCSV = """
latitude,longitude,bright_ti4,acq_date,confidence,frp
47.9,1.9,330.5,2026-07-14,n,12.5
47.8,1.8,340.0,2026-07-14,h,30.0
48.0,2.0,320.0,2026-07-15,l,5.0
"""

@MainActor
struct FiresViewModelTests {
    private let orleans = Location(name: "Orléans", latitude: 47.9, longitude: 1.9)

    /// Crée un view model branché sur un faux client réseau.
    private func makeViewModel(_ result: Result<Data, Error>, key: String = "CLE_DE_TEST") -> FiresViewModel {
        let vm = FiresViewModel(service: FirmsService(client: MockHTTPClient(result: result), mapKey: key))
        vm.startDate = .now      // un seul jour → une seule requête
        vm.endDate = .now
        return vm
    }

    @Test func loadsDetectionsAndStats() async {
        let vm = makeViewModel(.success(Data(firmsCSV.utf8)))
        await vm.load(for: orleans)
        guard case .loaded(let data) = vm.state else { Issue.record("attendu .loaded"); return }
        #expect(data.stats.count == 3)
        #expect(data.stats.busiestDay == BusiestDay(date: "2026-07-14", count: 2))
        #expect(data.stats.maxFRP == 30)
    }

    @Test func missingKeyGivesClearError() async {
        let vm = makeViewModel(.success(Data(firmsCSV.utf8)), key: "")
        await vm.load(for: orleans)
        guard case .failed(let error) = vm.state else { Issue.record("attendu .failed"); return }
        #expect(error == .missingAPIKEY)
    }

    @Test func networkErrorBecomesFailed() async {
        let vm = makeViewModel(.failure(URLError(.notConnectedToInternet)))
        await vm.load(for: orleans)
        guard case .failed(let error) = vm.state else { Issue.record("attendu .failed"); return }
        #expect(error == .network)
    }

    @Test func periodTooLongIsRefused() async {
        let vm = makeViewModel(.success(Data(firmsCSV.utf8)))
        vm.startDate = Calendar.current.date(byAdding: .day, value: -200, to: .now)!
        await vm.load(for: orleans)
        guard case .failed = vm.state else { Issue.record("attendu .failed"); return }
    }

    @Test func recentPeriodUsesNRTAndOldPeriodUsesArchive() {
        let vm = makeViewModel(.success(Data()))
        vm.startDate = Calendar.current.date(byAdding: .day, value: -5, to: .now)!
        #expect(vm.source == "VIIRS_SNPP_NRT")
        vm.startDate = Calendar.current.date(byAdding: .day, value: -365, to: .now)!
        #expect(vm.source == "VIIRS_SNPP_SP")
    }

    @Test func noPlaceStaysIdle() async {
        let vm = makeViewModel(.success(Data(firmsCSV.utf8)))
        await vm.load(for: nil)
        guard case .idle = vm.state else { Issue.record("attendu .idle"); return }
    }
}
