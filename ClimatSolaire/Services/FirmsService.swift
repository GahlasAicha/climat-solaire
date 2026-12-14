//
//  FirmsService.swift
//  ClimatSolaire
//
//  Created by tplocal on 13/12/2026.
//

import Foundation

struct FirmsService: Sendable {
    let client: HTTPClient
    let mapKey: String
    
    static let maxDaysPerRequest = 5
    static let maxConcurrent = 4

    init(client: HTTPClient = URLSessionClient(), mapKey: String = AppConfig.firmsKey) {
        self.client = client
        self.mapKey = mapKey
    }
    
    func detections(in box: BoundingBox, source: String, from start: Date, to end: Date) async throws -> [FireDetection] {
        guard !mapKey.isEmpty else { throw AppError.missingAPIKEY }
        let chunks = FirmsParsing.chunks(from: start, to: end, maxDays: Self.maxDaysPerRequest)
        return try await withThrowingTaskGroup(of:  [FireDetection].self) {
            group in var it = chunks.makeIterator()
            var all: [FireDetection] = []
            for _ in 0..<Self.maxConcurrent {
                guard let c = it.next() else { break }
                group.addTask { try await fetchChunk(box: box, source: source, chunk: c)}
            }
            while let result = try await group.next() {
                all += result
                if let c = it.next() {
                    group.addTask { try await fetchChunk(box: box, source: source, chunk: c) }
                }
            }
            return all
        }
    }
    private func fetchChunk(box: BoundingBox, source: String, chunk: DateChunk) async throws -> [FireDetection] {
            let s = "https://firms.modaps.eosdis.nasa.gov/api/area/csv/\(mapKey)/\(source)/\(box.apiString)/\(chunk.days)/\(FirmsParsing.isoDate(d: chunk.start))"
            guard let url = URL(string: s) else { throw AppError.decodin }
            let data = try await client.data(for: URLRequest(url: url))
            return try FirmsParsing.detections(fromCSV: String(decoding: data, as: UTF8.self))
        }
    
}
