//
//  CREParsing.swift
//  ClimatSolaire
//
//  Created by tplocal on 13/12/2026.
//

import Foundation

struct TariffRow: Equatable, Sendable {
    let start: Date
    let end: Date?
    let pricePerKWh: Double
}

struct CREColumns: Sendable{
    var start = "DATE_DEBUT"
    var end = "DATE_FIN"
    var price = "PART_VARIABLE_TTC"
    var power = "P_SOUSCRITE"
}

enum CREParsing {
    
    static func parseDecimal( text: String) -> Double? {
        Double(text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
    }
    
    static func parseDate( text: String) -> Date? {
        for format in ["yyyy-MM-dd", "dd/MM/yyyy"] {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.timeZone = TimeZone(identifier: "UTC")
            f.dateFormat = format
            if let d = f.date(from: String(text.prefix(10))) { return d}
        }
        return nil
    }
    
    static func currenttariff( rows:[TariffRow],  at date: Date) -> TariffRow? {
        rows.filter{ $0.start <= date && ($0.end.map { $0 >= date } ?? true) }.max{ $0.start < $1.start}
    }
    
    static func rows(fromTabularJSON data: Data, columns: CREColumns, referencePower: Int = Constants.creReferencePowerKVA) throws -> [TariffRow] {
        
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any], let items = root["data"] as? [[String: Any]] else { throw AppError.decodin }
        return items.compactMap{
            item in if let p = text(v: item[columns.power]), let v = parseDecimal(text: p), Int(v) != referencePower { return nil }
            guard let s = text(v: item[columns.start]),
                let start = parseDate(text: s), let p = text(v: item[columns.price]), let raw = parseDecimal(text: p) else { return nil }
            let price = raw
            return TariffRow(start: start, end: text( v: item[columns.end]).flatMap(parseDate), pricePerKWh: price)
        }
    }
    
    private static func text( v: Any?) -> String? {
        switch v {
                case let s as String: s.isEmpty ? nil : s
                case let n as NSNumber: n.stringValue
                default: nil
                }
    }
    
    private static func number(_ v: Any?) -> Double? {
        switch v {
        case let n as NSNumber: n.doubleValue
        case let s as String:   parseDecimal(text: s)
        default: nil
        }
    }
    
    static func nextLink(in data: Data) -> URL? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let links = root["links"] as? [String: Any],
              let next = links["next"] as? String else { return nil }
        return URL(string: next)
    }
    
    
}
