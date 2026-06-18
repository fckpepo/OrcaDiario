import Foundation
import SwiftData

/// Posição de investimento / meta (replica METAS/RESERVAS da planilha).
/// Suporta crypto (BTC), stable (USDT), renda fixa (CDB, NEXO) etc.
@Model
final class InvestmentHolding {
    var id: UUID = UUID()
    var name: String
    /// "BTC", "USDT", "CDB", "NEXO", "BTC CEX" etc.
    var assetType: String
    /// Quantidade (para crypto/stable) ou 1.0 para valores fixos
    var quantity: Decimal
    /// Preço unitário em BRL (editável manualmente ou derivado de taxas)
    var unitPriceBRL: Decimal
    var notes: String?

    init(
        name: String,
        assetType: String,
        quantity: Decimal,
        unitPriceBRL: Decimal,
        notes: String? = nil
    ) {
        self.name = name
        self.assetType = assetType
        self.quantity = quantity
        self.unitPriceBRL = unitPriceBRL
        self.notes = notes
    }

    /// Valor total em BRL (sempre calculado)
    var totalValueBRL: Decimal {
        quantity * unitPriceBRL
    }
}
