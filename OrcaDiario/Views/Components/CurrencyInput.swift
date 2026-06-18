import SwiftUI

/// Componente de input de valor em Real.
/// Pode ser evoluído para um input mais sofisticado com botões +10/50 etc.
/// Por enquanto, o AddExpenseSheet usa um TextField simples com bom visual.
struct CurrencyInput: View {
    @Binding var value: Decimal
    @State private var text: String = ""

    var body: some View {
        HStack {
            Text("R$")
                .font(.title3)
                .foregroundStyle(.secondary)

            TextField("0,00", text: $text)
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .keyboardType(.decimalPad)
                .onAppear {
                    text = CurrencyFormatter.decimalString(from: value)
                }
                .onChange(of: text) { _, new in
                    value = CurrencyFormatter.decimal(from: new)
                }
        }
    }
}
