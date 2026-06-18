import Foundation
import SwiftData

/// Configurações globais do usuário + taxas de referência (como na planilha).
/// Mantido como um único registro (id fixo) para simplicidade.
@Model
final class UserSettings {
    // ID fixo para buscar/atualizar o registro único
    var id: UUID = UUID()

    // Renda principal (MEI / Salário)
    var monthlyIncome: Decimal = 7754.35

    // Alocação para Metas/Investimentos (valor em R$)
    var savingsAllocation: Decimal = 500.00

    // Taxas manuais (como a planilha original - sem API)
    var usdToBrl: Decimal = 5.19
    var btcToBrl: Decimal = 10105.46
    var nexoToBrl: Decimal = 6.96

    // Última atualização (para UX)
    var lastRatesUpdate: Date = Date()

    // Preferências
    var preferredPaymentMethods: [String] = ["Pix", "Cartão de Crédito", "Dinheiro", "Cartão de Débito"]

    init(
        monthlyIncome: Decimal = 7754.35,
        savingsAllocation: Decimal = 500.00,
        usdToBrl: Decimal = 5.19,
        btcToBrl: Decimal = 10105.46,
        nexoToBrl: Decimal = 6.96
    ) {
        self.monthlyIncome = monthlyIncome
        self.savingsAllocation = savingsAllocation
        self.usdToBrl = usdToBrl
        self.btcToBrl = btcToBrl
        self.nexoToBrl = nexoToBrl
        self.lastRatesUpdate = Date()
    }

    // Útil para exibir "última atualização"
    var formattedLastUpdate: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter.string(from: lastRatesUpdate)
    }
}
