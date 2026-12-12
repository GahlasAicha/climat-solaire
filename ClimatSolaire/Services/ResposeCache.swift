//
//  ResposeCache.swift
//  ClimatSolaire
//
//  Created by tplocal on 12/12/2026.
//

import Foundation

final class ResposeCache: Sendable {
    private let directory: URL
    
    init(directory: URL? = nil) {
        let base = directory ?? FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("PowerCache")
        self .directory = base
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true,)
    }
    
    private func fileURL( key: String) -> URL {
        let safe = String(key.map{ $0.isLetter || $0.isNumber ? $0 : "_" })
        return directory.appendingPathComponent(String(safe.suffix(180))).appendingPathExtension("json")
    }
    func read( key: String) -> Data? { try? Data(contentsOf: fileURL(key: key))
    }
    func write(_ data: Data, key: String) { try? data.write(to: fileURL(key: key), options: .atomic)
    }

}
