//
//  CREService.swift
//  ClimatSolaire
//
//  Created by tplocal on 13/12/2026.
//

import Foundation

struct CREService: Sendable {
    let client: HTTPClient
    let resourceID: String  // "c13d05e5-9e55-4d03-bf7e-042a2ade7e49"
    var columns = CREColumns()
    
    init(client: HTTPClient = URLSessionClient(), resourceID: String) {
        self.client = client
        self.resourceID = resourceID
    }
    
    func currentBasePrice(at date: Date = .now) async throws -> TariffRow {
        var comp = URLComponents(string: "https://tabular-api.data.gouv.fr/api/resources/\(resourceID)/data/")!
        comp.queryItems = [.init(name: "page_size", value: "50")]
        let data = try await client.data(for: URLRequest(url: comp.url!))
        let rows = try CREParsing.rows(fromTabularJSON: data, columns: columns)
        guard let t = CREParsing.currenttariff(rows: rows, at: date) else { throw AppError.noData }
        return t
    }
    
    func allRows() async throws -> [TariffRow] {
        var url: URL? = {
                var c = URLComponents(string: "https://tabular-api.data.gouv.fr/api/resources/\(resourceID)/data/")!
                c.queryItems = [.init(name: "page_size", value: "50")]
                return c.url
            }()
        var rows: [TariffRow] = []
        var pages = 0
        while let current = url, pages < 20 {
                let data = try await client.data(for: URLRequest(url: current))
                rows += try CREParsing.rows(fromTabularJSON: data, columns: columns)
                url = CREParsing.nextLink(in: data)
                pages += 1
            }
        return rows
    }
}
