//
//  Persistence.swift
//  CryptoTracker
//
//  Created by francisco eduardo aramburo reyes on 28/10/25.
//

import CoreData

struct PersistenceController {
    static let shared = PersistenceController()

    static var preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext
        
        for i in 0..<3 {
            let holding = Holding(context: viewContext)
            holding.id = UUID()
            holding.symbol = ["bitcoin", "ethereum", "cardano"][i]
            holding.buyPrice = [45000.0, 3000.0, 1.5][i]
            holding.buyAt = Date()
            holding.note = "Inversión de prueba \(i + 1)"
        }
        
        do {
            try viewContext.save()
        } catch {
            print("Error guardando preview: \(error)")
        }
        
        return result
    }()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "Model")
        
        if inMemory {
            if let description = container.persistentStoreDescriptions.first {
                description.url = URL(fileURLWithPath: "/dev/null")
            }
        }
        
        container.loadPersistentStores { storeDescription, error in
            if let error = error as NSError? {
                print("Error cargando Core Data: \(error)")
                
                // Intenta resetear si hay error
                if let storeURL = storeDescription.url {
                    try? FileManager.default.removeItem(at: storeURL)
                }
                
                fatalError("Error de Core Data: \(error), \(error.userInfo)")
            }
        }
        
        container.viewContext.automaticallyMergesChangesFromParent = true
    }
}
