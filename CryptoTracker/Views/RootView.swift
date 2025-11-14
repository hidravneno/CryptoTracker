//
// RootView.swift
// CryptoTracker
//
// Created by francisco eduardo aramburo reyes on 28/10/25.
//

import SwiftUI
import CoreData
import UniformTypeIdentifiers

struct RootView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var viewModel: HoldingsViewModel
    
    @State private var showingExporter = false
    @State private var showingImporter = false
    @State private var documentToExport: HoldingsDocument?
    @State private var showingAddHolding = false
    
    init() {
       
        let context = PersistenceController.shared.container.viewContext
        _viewModel = StateObject(wrappedValue: HoldingsViewModel(context: context))
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                if viewModel.holdings.isEmpty && !viewModel.isLoading {
                    EmptyStateView()
                } else {
                    // List of holdings
                    List {
                        ForEach(viewModel.holdings, id: \.buyAtISO) { holding in
                            HoldingRow(holding: holding)
                        }
                        .onDelete { indexSet in
                            indexSet.forEach { index in
                                viewModel.deleteHolding(viewModel.holdings[index])
                            }
                        }
                    }
                    .refreshable {
                        viewModel.loadHoldings()
                    }
                }
                
                // Loading overlay
                if viewModel.isLoading {
                    LoadingOverlay()
                }
                
                // Error overlay
                if let error = viewModel.errorMessage {
                    ErrorOverlay(message: error) {
                        viewModel.retry()
                    }
                }
            }
            .navigationTitle("Portfolio")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        Button(action: {
                            documentToExport = viewModel.exportDocument()
                            showingExporter = true
                        }) {
                            Label("Export JSON", systemImage: "square.and.arrow.up")
                        }
                        
                        Button(action: {
                            showingImporter = true
                        }) {
                            Label("Import JSON", systemImage: "square.and.arrow.down")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        showingAddHolding = true
                    }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .fileExporter(
                isPresented: $showingExporter,
                document: documentToExport,
                contentType: .json,
                defaultFilename: "crypto-holdings.json"
            ) { result in
                switch result {
                case .success(let url):
                    print("Exported to: \(url)")
                case .failure(let error):
                    viewModel.errorMessage = "Error exporting: \(error.localizedDescription)"
                }
            }
            .fileImporter(
                isPresented: $showingImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    
                    guard url.startAccessingSecurityScopedResource() else {
                        viewModel.errorMessage = "Could not access the file"
                        return
                    }
                    defer { url.stopAccessingSecurityScopedResource() }
                    
                    do {
                        let data = try Data(contentsOf: url)
                        let decoder = JSONDecoder()
                        
                        let importedHoldings = try decoder.decode([HoldingDTO].self, from: data)
                        let document = HoldingsDocument(holdings: importedHoldings)
                        viewModel.importHoldings(from: document)
                    } catch {
                        viewModel.errorMessage = "Error importing: \(error.localizedDescription)"
                    }
                case .failure(let error):
                    viewModel.errorMessage = "Error importing: \(error.localizedDescription)"
                }
            }
            .sheet(isPresented: $showingAddHolding) {
                AddHoldingView(viewModel: viewModel)
            }
            .onAppear {
                viewModel.loadHoldings()
            }
        }
    }
}

// MARK: - Empty State View

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("No investments yet")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Add your first cryptocurrency investment")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }
}

// MARK: - Loading Overlay

struct LoadingOverlay: View {
    var body: some View {
        ZStack {
            Color.black.opacity(0.3)
                .ignoresSafeArea()
            
            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.5)
                    .tint(.white)
                
                Text("Loading prices...")
                    .foregroundColor(.white)
                    .font(.headline)
            }
            .padding(30)
            .background(Color(uiColor: .systemGray6))
            .cornerRadius(16)
        }
    }
}

// MARK: - Error Overlay

struct ErrorOverlay: View {
    let message: String
    let onRetry: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 50))
                .foregroundColor(.red)
            
            Text("Error")
                .font(.title2)
                .fontWeight(.bold)
            
            Text(message)
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            Button(action: onRetry) {
                HStack {
                    Image(systemName: "arrow.clockwise")
                    Text("Retry")
                }
                .font(.headline)
                .foregroundColor(.white)
                .padding(.horizontal, 30)
                .padding(.vertical, 12)
                .background(Color.blue)
                .cornerRadius(10)
            }
        }
        .padding(40)
        .background(Color(uiColor: .systemBackground))
        .cornerRadius(20)
        .shadow(radius: 20)
        .padding(40)
    }
}

// MARK: - HoldingRow

struct HoldingRow: View {
   
    let holding: HoldingDTO
    
    var delta: Double {
        (holding.currentPrice ?? 0) - holding.buyPrice
    }
    
    var percentChange: Double {
        guard holding.buyPrice > 0 else { return 0 }
        return (delta / holding.buyPrice) * 100
    }
    
    var isProfit: Bool {
        delta >= 0
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(holding.symbol.uppercased())
                    .font(.title2)
                    .fontWeight(.bold)
                
                Spacer()
                
                Image(systemName: isProfit ? "arrow.up.right" : "arrow.down.right")
                    .foregroundColor(isProfit ? .green : .red)
                    .font(.title3)
            }
            
            HStack {
                VStack(alignment: .leading) {
                    Text("Buy Price")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("$\(holding.buyPrice, specifier: "%.2f")")
                        .font(.body)
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Text("Current Price")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("$\(holding.currentPrice ?? 0, specifier: "%.2f")")
                        .font(.body)
                        .fontWeight(.semibold)
                }
            }
            
            Divider()
            
            HStack {
                VStack(alignment: .leading) {
                    Text("Δ Change")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(isProfit ? "+" : "")$\(delta, specifier: "%.2f")")
                        .font(.headline)
                        .foregroundColor(isProfit ? .green : .red)
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Text("% Change")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(isProfit ? "+" : "")\(percentChange, specifier: "%.2f")%")
                        .font(.headline)
                        .foregroundColor(isProfit ? .green : .red)
                }
            }
            
            if let note = holding.note, !note.isEmpty {
                Text(note)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.top, 4)
            }
            
            Text("Purchased: \(formatDate(holding.buyAtISO))")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 8)
    }
    
    private func formatDate(_ isoString: String) -> String {
        guard let date = ISO8601DateFormatter().date(from: isoString) else {
            return isoString
        }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

#Preview {
    RootView()
        .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
}
