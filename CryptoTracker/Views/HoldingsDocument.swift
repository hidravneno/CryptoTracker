//
//  HoldingsDocument.swift
//  CryptoTracker
//
//  Created by francisco eduardo aramburo reyes on 29/10/25.
//

import SwiftUI
import UniformTypeIdentifiers

struct HoldingsDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    
    var holdings: [HoldingDTO]
    
    init(holdings: [HoldingDTO] = []) {
        self.holdings = holdings
    }
    
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        
        let decoder = JSONDecoder()
        holdings = try decoder.decode([HoldingDTO].self, from: data)
    }
    
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        
        let data = try encoder.encode(holdings)
        return FileWrapper(regularFileWithContents: data)
    }
}
