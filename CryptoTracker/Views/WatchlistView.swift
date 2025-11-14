//
//  WatchlistView.swift
//  CryptoTracker
//
//  Created by francisco eduardo aramburo reyes on 27/10/25.
//

import SwiftUI

struct WatchlistView: View {
    @StateObject private var vm = WatchlistViewModel()
    @State private var newSymbol = ""
    @State private var pasteSymbols = ""

    var body: some View {
        NavigationView {
            VStack {
                HStack {
                    TextField("Add symbol (BTC)", text: $newSymbol)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    Button("Add") {
                        vm.add(symbol: newSymbol)
                        newSymbol = ""
                    }
                    .disabled(newSymbol.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding()

                HStack {
                    TextField("Paste comma-separated list", text: $pasteSymbols)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    Button("Add All") {
                        vm.addFromCommaSeparatedList(pasteSymbols)
                        pasteSymbols = ""
                    }
                }
                .padding()

                List {
                    ForEach(vm.symbols, id: \.self) { symbol in
                        Text(symbol)
                    }
                    .onDelete(perform: vm.remove)
                }
            }
            .navigationTitle("Watch list 📈")
        }
    }
}
