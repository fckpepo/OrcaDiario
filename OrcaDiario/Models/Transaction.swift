import Foundation
import SwiftData

/// Transação / Despesa variável registrada pelo usuário.
/// Suporta data qualquer (passado, hoje, futuro) para histórico.
@Model
final class Transaction {
    var id: UUID = UUID()
    var date: Date
    var amount: Decimal          // Sempre positivo (gasto)
    var category: String         // Ex: "Academia", "Luz", "Mercado", "Outros"
    var paymentMethod: String?   // "Pix", "Cartão de Crédito", "Dinheiro", etc.
    var notes: String?

    init(
        date: Date = Date(),
        amount: Decimal,
        category: String,
        paymentMethod: String? = nil,
        notes: String? = nil
    ) {
        self.date = date
        self.amount = amount
        self.category = category
        self.paymentMethod = paymentMethod
        self.notes = notes
    }
}
