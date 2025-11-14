//
//  JSONFile.swift
//  CryptoTracker
//
//  Created by francisco eduardo aramburo reyes on 28/10/25.
//

import SwiftUI
import UniformTypeIdentifiers

public struct JSONFile: FileDocument {
    public static var readableContentTypes: [UTType] = [.json]
    
    public var data: Data
    
    public init(data: Data) {
        self.data = data
    }
    
    public init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }
    
    public func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        return .init(regularFileWithContents: data)
    }
}
