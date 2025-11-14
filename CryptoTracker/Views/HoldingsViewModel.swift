//
//  HoldingsViewModel.swift
//  CryptoTracker
//
//  Created by francisco eduardo aramburo reyes on 29/10/25.
//

import Foundation
import CoreData
import Combine

@MainActor
class HoldingsViewModel: ObservableObject {
    @Published var holdings: [HoldingDTO] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let api = CryptoAPI()
    private let viewContext: NSManagedObjectContext
    private var currentTask: Task<Void, Never>?
    
    init(context: NSManagedObjectContext) {
        self.viewContext = context
    }
    
    // Cargar holdings desde Core Data
    func loadHoldings() {
        print("🔄 Iniciando carga de holdings...")
        currentTask?.cancel()
        
        let request: NSFetchRequest<Holding> = Holding.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Holding.buyAt, ascending: false)]
        
        do {
            let fetchedHoldings = try viewContext.fetch(request)
            print("✅ Holdings encontrados en Core Data: \(fetchedHoldings.count)")
            
            // Log de cada holding
            for holding in fetchedHoldings {
                print("   📦 Symbol: \(holding.symbol ?? "nil"), BuyPrice: \(holding.buyPrice), BuyAt: \(holding.buyAt?.description ?? "nil")")
            }
            
            let symbols = fetchedHoldings.compactMap { $0.symbol }
            print("📊 Símbolos a buscar precios: \(symbols)")
            
            // Si no hay símbolos, mostrar holdings sin precios
            if symbols.isEmpty {
                print("⚠️ No hay símbolos, mostrando holdings sin precios actuales")
                self.holdings = makeDTOs(from: fetchedHoldings) { _ in nil }
                return
            }
            
            // Fetch precios actuales con nueva tarea
            currentTask = Task {
                await fetchCurrentPrices(for: symbols, holdings: fetchedHoldings)
            }
        } catch {
            print("❌ Error al cargar holdings: \(error)")
            print("❌ Detalle del error: \(error.localizedDescription)")
            if let nsError = error as NSError? {
                print("❌ Error domain: \(nsError.domain), code: \(nsError.code)")
                print("❌ User info: \(nsError.userInfo)")
            }
            errorMessage = "Error al cargar holdings: \(error.localizedDescription)"
        }
    }
    
    // Fetch precios actuales desde la API
    private func fetchCurrentPrices(for symbols: [String], holdings: [Holding]) async {
        guard !symbols.isEmpty else {
            self.holdings = makeDTOs(from: holdings) { _ in nil }
            return
        }
        
        print("🌐 Iniciando fetch de precios para \(symbols.count) símbolos")
        isLoading = true
        
        do {
            // Limitar a 3-4 símbolos por batch
            let batchSize = 4
            var allPrices: [(symbol: String, price: Double, date: Date)] = []
            
            for i in stride(from: 0, to: symbols.count, by: batchSize) {
                // Verificar si la tarea fue cancelada
                if Task.isCancelled {
                    print("⚠️ Tarea cancelada")
                    isLoading = false
                    return
                }
                
                let end = min(i + batchSize, symbols.count)
                let batch = Array(symbols[i..<end])
                
                print("📡 Fetching batch: \(batch)")
                let prices = try await api.fetchPrices(for: batch)
                print("✅ Precios recibidos: \(prices)")
                allPrices.append(contentsOf: prices)
            }
            
            let priceDict = Dictionary(uniqueKeysWithValues: allPrices.map { ($0.symbol, ($0.price, $0.date)) })
            
            print("💰 Diccionario de precios: \(priceDict)")
            
            self.holdings = makeDTOs(from: holdings) { symbol in
                priceDict[symbol.lowercased()]
            }
            
            print("✅ Holdings procesados: \(self.holdings.count)")
            errorMessage = nil
        } catch {
            print("⚠️ Error al fetch precios (holdings se mostrarán sin precio actual): \(error)")
            print("⚠️ Detalle: \(error.localizedDescription)")
            
            // Mostrar holdings SIN precio actual en lugar de error
            self.holdings = makeDTOs(from: holdings) { _ in nil }
            
            // NO mostrar error de overlay cuando solo falla la API de precios
            // errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    // Reintentar carga después de error
    func retry() {
        print("🔄 Reintentando carga...")
        errorMessage = nil
        loadHoldings()
    }
    
    // MARK: - Export
    func exportDocument() -> HoldingsDocument {
        print("📤 Exportando \(holdings.count) holdings")
        return HoldingsDocument(holdings: holdings)
    }
    
    // MARK: - Import
    func importHoldings(from document: HoldingsDocument) {
        print("📥 Importando \(document.holdings.count) holdings")
        for dto in document.holdings {
            upsertHolding(from: dto, in: viewContext)
        }
        
        do {
            try viewContext.save()
            print("✅ Holdings importados correctamente")
            loadHoldings()
        } catch {
            print("❌ Error al importar: \(error)")
            errorMessage = "Error al importar: \(error.localizedDescription)"
        }
    }
    
    // Agregar un nuevo holding
    func addHolding(symbol: String, buyPrice: Double, note: String?) {
        print("➕ Agregando nuevo holding: \(symbol) a $\(buyPrice)")
        let holding = Holding(context: viewContext)
        holding.id = UUID()
        holding.symbol = symbol
        holding.buyPrice = buyPrice
        holding.buyAt = Date()
        holding.note = note
        
        do {
            try viewContext.save()
            print("✅ Holding guardado correctamente")
            
            // Limpiar cualquier error previo antes de recargar
            errorMessage = nil
            
            loadHoldings()
        } catch {
            print("❌ Error al guardar: \(error)")
            errorMessage = "Error al guardar: \(error.localizedDescription)"
        }
    }
    
    // Eliminar holding
    func deleteHolding(_ dto: HoldingDTO) {
        print("🗑️ Eliminando holding: \(dto.symbol)")
        let request: NSFetchRequest<Holding> = Holding.fetchRequest()
        
        guard let buyAtDate = ISO8601DateFormatter().date(from: dto.buyAtISO) else {
            print("❌ No se pudo convertir fecha ISO: \(dto.buyAtISO)")
            errorMessage = "Error al eliminar: fecha inválida"
            return
        }
        
        request.predicate = NSPredicate(
            format: "symbol == %@ AND buyAt == %@",
            dto.symbol,
            buyAtDate as NSDate
        )
        
        do {
            if let holding = try viewContext.fetch(request).first {
                viewContext.delete(holding)
                try viewContext.save()
                print("✅ Holding eliminado correctamente")
                loadHoldings()
            } else {
                print("⚠️ No se encontró el holding para eliminar")
            }
        } catch {
            print("❌ Error al eliminar: \(error)")
            errorMessage = "Error al eliminar: \(error.localizedDescription)"
        }
    }
    
    // MARK: - Debug: Limpiar todos los datos
    func clearAllData() {
        print("🗑️ Limpiando todos los datos...")
        let fetchRequest: NSFetchRequest<NSFetchRequestResult> = Holding.fetchRequest()
        let deleteRequest = NSBatchDeleteRequest(fetchRequest: fetchRequest)
        
        do {
            try viewContext.execute(deleteRequest)
            try viewContext.save()
            print("✅ Todos los datos eliminados")
            loadHoldings()
        } catch {
            print("❌ Error al limpiar datos: \(error)")
            errorMessage = "Error al limpiar datos: \(error.localizedDescription)"
        }
    }
}
