//
//  Mapping.swift
//  CryptoTracker
//
//  Created by francisco eduardo aramburo reyes on 28/10/25.
//

import CoreData

// MARK: - Core Data <-> DTO mapping

func makeDTOs(from holdings: [Holding], currentPrice: (String) -> (Double, Date)?) -> [HoldingDTO] {
    holdings.compactMap { h in
        guard let symbol = h.symbol, let buyAt = h.buyAt else { return nil }
        let cur = currentPrice(symbol)
        return HoldingDTO(symbol: symbol,
                          buyPrice: h.buyPrice,
                          buyAtISO: HoldingDTO.iso(buyAt),
                          currentPrice: cur?.0,
                          currentAtISO: cur.map { HoldingDTO.iso($0.1) },
                          note: h.note)
    }
}

// MARK: - Upsert logic

func upsertHolding(from dto: HoldingDTO, in ctx: NSManagedObjectContext) {
    let req: NSFetchRequest<Holding> = Holding.fetchRequest()
    
    guard let buyAtDate = ISO8601DateFormatter().date(from: dto.buyAtISO) else {
        print("Error: No se pudo convertir la fecha ISO: \(dto.buyAtISO)")
        return
    }
    
    req.predicate = NSPredicate(format: "symbol == %@ AND buyAt == %@",
                                dto.symbol,
                                buyAtDate as NSDate)
    req.fetchLimit = 1
    
    let existing = try? ctx.fetch(req).first
    
    let h = existing ?? Holding(context: ctx)
    
    h.id = h.id ?? UUID()
    h.symbol = dto.symbol
    h.buyPrice = dto.buyPrice
    h.buyAt = buyAtDate
    h.note = dto.note
    
    // Guardar el contexto aquí
    try? ctx.save()
}
