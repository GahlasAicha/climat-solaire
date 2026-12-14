//
//  MockHTTPClient.swift
//  ClimatSolaireTests
//
//  Created by tplocal on 05/12/2026.
//

import Foundation
import Foundation
@testable import ClimatSolaire

struct MockHTTPClient: HTTPClient {
    let result: Result<Data, Error>
    func data(for request: URLRequest) async throws -> Data { try result.get() }
}

let powerJSON = """
{"properties":{"parameter":{"T2M":{"202001":3.1,"202013":11.5,"202113":11.9,"202213":-999.0}}}}
"""
