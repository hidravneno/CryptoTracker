//
//  WatchlistViewModel.swift
//  CryptoTracker
//
//  Created by francisco eduardo aramburo reyes on 27/10/25.
//

import SwiftUI
import Combine

@MainActor
class WatchlistViewModel: ObservableObject {
    @Published var symbols: [String] = []

    private let userDefaultsKey = "watchlistSymbols"

    init() {
        loadSymbols()
    }

    func loadSymbols() {
        if let saved = UserDefaults.standard.array(forKey: userDefaultsKey) as? [String] {
            symbols = saved
        }
    }

    func saveSymbols() {
        UserDefaults.standard.set(symbols, forKey: userDefaultsKey)
    }

    func add(symbol: String) {
        let trimmed = symbol.uppercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !symbols.contains(trimmed), symbols.count < 4 else { return }
        symbols.append(trimmed)
        saveSymbols()
    }

    func remove(at offsets: IndexSet) {
        symbols.remove(atOffsets: offsets)
        saveSymbols()
    }

    func addFromCommaSeparatedList(_ list: String) {
        let newSymbols = list
            .split(separator: ",")
            .map { $0.uppercased().trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        for sym in newSymbols {
            add(symbol: sym)
        }
    }
}
