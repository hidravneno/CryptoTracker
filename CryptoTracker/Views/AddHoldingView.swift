//
//  AddHoldingView.swift
//  CryptoTracker
//
//  Created by Francisco Eduardo Arámburo Reyes on 29/10/25.
//

import SwiftUI
import CoreData

struct AddHoldingView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: HoldingsViewModel
    
    @State private var symbol = ""
    @State private var buyPrice = ""
    @State private var note = ""
    @State private var showingError = false
    @State private var errorMessage = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Investment Information")) {
                    TextField("Symbol (e.g., bitcoin, ethereum)", text: $symbol)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    
                    TextField("Buy Price", text: $buyPrice)
                        .keyboardType(.decimalPad)
                }
                
                Section(header: Text("Note (optional)")) {
                    TextEditor(text: $note)
                        .frame(height: 100)
                }
                
                Section {
                    Button(action: addHolding) {
                        HStack {
                            Spacer()
                            Text("Add Holding")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(symbol.isEmpty || buyPrice.isEmpty)
                }
            }
            .navigationTitle("New Holding")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .alert("Error", isPresented: $showingError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
        }
    }
    
    private func addHolding() {
        // Validate price
        guard let price = Double(buyPrice.replacingOccurrences(of: ",", with: ".")),
              price > 0 else {
            errorMessage = "Please enter a valid price greater than 0"
            showingError = true
            return
        }
        
        // Validate symbol
        let cleanSymbol = symbol.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanSymbol.isEmpty else {
            errorMessage = "Please enter a valid symbol"
            showingError = true
            return
        }
        
        // Add the holding
        let noteText = note.trimmingCharacters(in: .whitespacesAndNewlines)
        viewModel.addHolding(
            symbol: cleanSymbol.lowercased(),
            buyPrice: price,
            note: noteText.isEmpty ? nil : noteText
        )
        
        dismiss()
    }
}

