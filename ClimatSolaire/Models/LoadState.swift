//
//  LoadState.swift
//  ClimatSolaire
//
//  Created by tplocal on 12/12/2026.
//

import SwiftUI
import Foundation

enum LoadStateapp<Value> {
    case idle  
    case loading
    case loaded(Value)
    case failed(AppError)
}
