//
//  CryptoAPI.swift
//  CryptoTracker
//
//  Created by francisco eduardo aramburo reyes on 28/10/25.
//

import Foundation

struct CryptoAPI {
    private let apiKey = "FREECRYPTO_API_KEY"
    private let baseURL = "https://api.freecryptoapi.com/v1"
    
    private func attemptFetch(url: URL, authHeader: (name: String, value: String)) async throws -> (price: Double, date: Date)? {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(authHeader.value, forHTTPHeaderField: authHeader.name)

        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            // Non-2xx: log and return nil so caller can try alternate auth
            let body = String(data: data, encoding: .utf8) ?? "<sin cuerpo legible>"
            print("[CryptoAPI] intento \(authHeader.name) -> HTTP\(http.statusCode) body: \(body)")
            return nil
        }
        let decoded = try JSONDecoder().decode(PriceResponse.self, from: data)
        return (decoded.price, Date())
    }
    
    // Fetch precio actual de un símbolo
    func fetchPrice(for symbol: String) async throws -> (price: Double, date: Date) {
        var components = URLComponents(string: "\(baseURL)/price")
        components?.queryItems = [
            URLQueryItem(name: "symbol", value: symbol.uppercased()),
            URLQueryItem(name: "currency", value: "USD")
        ]
        
        guard let url = components?.url else {
            throw NetworkError.invalidURL
        }
        
        // Intento 1: Authorization: Bearer <APIKEY>
        if let result = try await attemptFetch(url: url, authHeader: (name: "Authorization", value: "Bearer \(apiKey)")) {
            return result
        }
        // Intento 2: X-API-KEY: <APIKEY>
        if let result = try await attemptFetch(url: url, authHeader: (name: "X-API-KEY", value: apiKey)) {
            return result
        }
        // Si ambos fallan, arrojamos el error genérico existente
        throw NetworkError.invalidResponse
    }
    
    // Fetch múltiples precios en paralelo
    func fetchPrices(for symbols: [String]) async throws -> [(symbol: String, price: Double, date: Date)] {
        try await withThrowingTaskGroup(of: (String, Double, Date).self) { group in
            for symbol in symbols {
                group.addTask {
                    let result = try await fetchPrice(for: symbol)
                    return (symbol, result.price, result.date)
                }
            }
            
            var results: [(String, Double, Date)] = []
            for try await result in group {
                results.append(result)
            }
            return results
        }
    }
}

// Modelo para decodificar la respuesta de FreeCryptoAPI
struct PriceResponse: Codable {
    let price: Double
    let symbol: String
}

enum NetworkError: LocalizedError {
    case invalidURL
    case invalidResponse
    case dataNotFound
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "URL inválida"
        case .invalidResponse:
            return "Respuesta del servidor inválida"
        case .dataNotFound:
            return "No se encontraron datos"
        }
    }
}
