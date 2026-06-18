import Foundation
import SwiftData

/// Despesa fixa ou recorrente (planejamento mensal).
/// Replica as seções da planilha: Faturas, Contas, Assinaturas.
@Model
final class RecurringExpense {
    var id: UUID = UUID()
    var name: String
    var amount: Decimal
    /// Grupo/categoria para organização (FATURAS, CONTAS, ASSINATURAS, OUTROS)
    var group: String
    var isActive: Bool = true
    var notes: String?

    init(
        name: String,
        amount: Decimal,
        group: String,
        isActive: Bool = true,
        notes: String? = nil
    ) {
        self.name = name
        self.amount = amount
        self.group = group
        self.isActive = isActive
        self.notes = notes
    }
}

// Grupos padrão (fiéis à planilha)
enum ExpenseGroup: String, CaseIterable, Identifiable {
    case faturas = "Faturas"
    case contas = "Contas"
    case assinaturas = "Assinaturas"
    case outros = "Outros"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .faturas: "creditcard"
        case .contas: "bolt.house"
        case .assinaturas: "repeat"
        case .outros: "ellipsis.circle"
        }
    }
}
