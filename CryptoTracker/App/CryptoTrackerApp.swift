//
//  CryptoTrackerApp.swift
//  CryptoTracker
//
//  Created by francisco eduardo aramburo reyes on 27/10/25.
//

import SwiftUI
import CoreData


@main
struct CryptoTrackerApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
