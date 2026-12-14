//
//  FirmsParsing.swift
//  ClimatSolaire
//
//  Created by tplocal on 13/12/2026.
//

import Foundation

struct FireDetection: Equatable, Sendable {
    let latitude: Double
    let longitude: Double
    let date: String
    let frp: Double?
    let confidence: String
}
struct DateChunk: Equatable, Sendable {
    let start: Date
    let days: Int
}
struct BusiestDay: Equatable, Sendable {
    let date: String
    let count: Int
}
struct FireStats: Equatable, Sendable {
    let count: Int
    let busiestDay: BusiestDay?
    let maxFRP: Double?
}

extension Calendar {
    static var utcGregorian: Calendar {
            var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c
        }
}

enum FirmsParsing {
    static func isoDate( d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: d)
    }
    static func detections(fromCSV csv: String) throws -> [FireDetection] {
        let lines = csv.split(whereSeparator: \.isNewline)
        guard let head = lines.first else { return [] }
        let h = head.split(separator: ",", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
        guard let iLat = h.firstIndex(of: "latitude"), let iLon = h.firstIndex(of: "longitude"),
              let iDate = h.firstIndex(of: "acq_date"), let iConf = h.firstIndex(of: "confidence"),
              let iFrp = h.firstIndex(of: "frp") else {
            throw csv.lowercased().contains("invalid") ? AppError.missingAPIKEY : AppError.decodin
        }
        return lines.dropFirst().compactMap { line in
            let c = line.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
            guard c.count > max(iLat, iLon, iDate, iConf, iFrp),
                  let la = Double(c[iLat]), let lo = Double(c[iLon]) else { return nil }
            return FireDetection(latitude: la, longitude: lo, date: c[iDate], frp: Double(c[iFrp]), confidence: c[iConf])
        }
    }
    
    static func chunks(from start: Date, to end: Date, maxDays: Int, calendar: Calendar = .utcGregorian) -> [DateChunk] {
            var cursor = calendar.startOfDay(for: start)
            let last = calendar.startOfDay(for: end)
            var out: [DateChunk] = []
            while cursor <= last {
                let remaining = (calendar.dateComponents([.day], from: cursor, to: last).day ?? 0) + 1
                let days = min(maxDays, remaining)
                out.append(DateChunk(start: cursor, days: days))
                cursor = calendar.date(byAdding: .day, value: days, to: cursor)!
            }
            return out
        }
    static func stats( d: [FireDetection]) -> FireStats {
        let byDay = Dictionary(grouping: d, by: \.date).mapValues(\.count)
        let busiest = byDay.max { a, b in a.value != b.value ? a.value < b.value : a.key > b.key }
                    .map { BusiestDay(date: $0.key, count: $0.value) }
        return FireStats(count: d.count, busiestDay: busiest, maxFRP: d.compactMap(\.frp).max())
    }
    
    
    static func pickSource(availabilityCSV: String, candidates: [String], start: String, end: String) -> String? {
        var ranges: [String: (String, String)] = [:]
        for line in availabilityCSV.split(whereSeparator: \.isNewline).dropFirst() {
                    let c = line.split(separator: ",").map(String.init)
                    if c.count >= 3 { ranges[c[0]] = (c[1], c[2]) }
                }
        return candidates.first { id in ranges[id].map { $0.0 <= start && end <= $0.1 } ?? false }
    }
}
