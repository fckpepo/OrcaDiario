import Foundation

/// Formatação profissional em Real brasileiro.
/// Sempre use Decimal. Nunca Double para valores monetários.
enum CurrencyFormatter {

    static let brlFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.currencyCode = "BRL"
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        formatter.usesGroupingSeparator = true
        return formatter
    }()

    static let decimalFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        formatter.usesGroupingSeparator = true
        return formatter
    }()

    /// R$ 1.234,56 (para exibição principal)
    static func string(from value: Decimal) -> String {
        // NumberFormatter espera NSDecimalNumber
        let nsDecimal = NSDecimalNumber(decimal: value)
        return brlFormatter.string(from: nsDecimal) ?? "R$ 0,00"
    }

    /// 1.234,56 (sem símbolo, útil em inputs)
    static func decimalString(from value: Decimal) -> String {
        let nsDecimal = NSDecimalNumber(decimal: value)
        return decimalFormatter.string(from: nsDecimal) ?? "0,00"
    }

    /// Parse seguro de string brasileira ("1.234,56" ou "1234.56") para Decimal.
    /// Retorna 0 se falhar.
    static func decimal(from string: String) -> Decimal {
        let cleaned = string
            .replacingOccurrences(of: "R$", with: "")
            .replacingOccurrences(of: " ", with: "")
            .trimmingCharacters(in: .whitespaces)

        // Tenta o formatter brasileiro primeiro
        if let number = decimalFormatter.number(from: cleaned) {
            return number.decimalValue
        }

        // Fallback para ponto decimal americano
        let usFormatter = NumberFormatter()
        usFormatter.numberStyle = .decimal
        usFormatter.locale = Locale(identifier: "en_US")
        if let number = usFormatter.number(from: cleaned) {
            return number.decimalValue
        }

        // Último recurso: tentar Double
        if let double = Double(cleaned.replacingOccurrences(of: ",", with: ".")) {
            return Decimal(double)
        }

        return 0
    }

    /// Versão compacta para grandes valores (ex: R$ 12,3 mil) - opcional para futuro.
    static func compactString(from value: Decimal) -> String {
        let absValue = abs(value)
        if absValue >= 1_000_000 {
            return "R$ " + String(format: "%.1f mi", Double(truncating: NSDecimalNumber(decimal: value / 1_000_000)))
        } else if absValue >= 10_000 {
            return "R$ " + String(format: "%.0f mil", Double(truncating: NSDecimalNumber(decimal: value / 1_000)))
        }
        return string(from: value)
    }
}
