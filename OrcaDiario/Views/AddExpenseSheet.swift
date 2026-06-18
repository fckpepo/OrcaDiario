import SwiftUI
import SwiftData

/// Formulário premium para adicionar/editar despesa.
/// UX excelente: valor grande, data fácil, categorias fiéis à planilha, métodos de pagamento.
struct AddExpenseSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query private var allRecurring: [RecurringExpense]

    @State private var amountString: String = ""
    @State private var selectedDate: Date = Date()
    @State private var category: String = "Mercado"
    @State private var paymentMethod: String = "Pix"
    @State private var notes: String = ""

    @State private var showingCustomCategory = false
    @State private var customCategory: String = ""

    private var isEditing: Bool { editingTransaction != nil }
    private var editingTransaction: Transaction?

    // Categorias padrão inspiradas na planilha + comuns do dia a dia
    private let defaultCategories = [
        "Luz", "Gás", "Contador", "Academia", "YouTube",
        "Mercado Livre", "Apple", "Vivo Easy", "Seguro Carro", "Seguro Cel",
        "VPN", "DAS/MEI", "Mercado", "Alimentação", "Transporte",
        "Farmácia", "Outros"
    ]

    private let paymentOptions = ["Pix", "Cartão de Crédito", "Cartão de Débito", "Dinheiro", "Transferência"]

    init(transaction: Transaction? = nil) {
        _editingTransaction = State(initialValue: transaction)
        if let tx = transaction {
            _amountString = State(initialValue: CurrencyFormatter.decimalString(from: tx.amount))
            _selectedDate = State(initialValue: tx.date)
            _category = State(initialValue: tx.category)
            _paymentMethod = State(initialValue: tx.paymentMethod ?? "Pix")
            _notes = State(initialValue: tx.notes ?? "")
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                // VALOR - destaque
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Valor da despesa")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        HStack(alignment: .firstTextBaseline) {
                            Text("R$")
                                .font(.system(size: 34, weight: .medium))
                                .foregroundStyle(.secondary)
                            TextField("0,00", text: $amountString)
                                .font(.system(size: 42, weight: .bold, design: .rounded))
                                .keyboardType(.decimalPad)
                                .onChange(of: amountString) { _, newValue in
                                    // Permite apenas números e vírgula/ponto
                                    let filtered = newValue.filter { "0123456789.,".contains($0) }
                                    if filtered != newValue {
                                        amountString = filtered
                                    }
                                }
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text(" ")
                }

                // Data
                Section {
                    DatePicker(
                        "Data",
                        selection: $selectedDate,
                        displayedComponents: [.date]
                    )
                    .datePickerStyle(.graphical)
                } header: {
                    Text("Quando")
                }

                // Categoria
                Section {
                    // Chips horizontais
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(defaultCategories, id: \.self) { cat in
                                CategoryChip(
                                    title: cat,
                                    isSelected: category == cat,
                                    action: { category = cat }
                                )
                            }

                            Button {
                                customCategory = ""
                                showingCustomCategory = true
                            } label: {
                                Label("Outra", systemImage: "plus")
                                    .labelStyle(.titleAndIcon)
                            }
                            .buttonStyle(.bordered)
                            .tint(.secondary)
                        }
                        .padding(.vertical, 4)
                    }

                    // Categoria atual
                    HStack {
                        Text("Selecionada")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(category)
                            .fontWeight(.medium)
                    }
                } header: {
                    Text("Categoria")
                }

                // Método de pagamento
                Section {
                    Picker("Pagamento", selection: $paymentMethod) {
                        ForEach(paymentOptions, id: \.self) { method in
                            Text(method).tag(method)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Como pagou")
                }

                // Notas
                Section {
                    TextField("Opcional — ex: supermercado, café com cliente...", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                } header: {
                    Text("Observação")
                }
            }
            .navigationTitle(isEditing ? "Editar Despesa" : "Nova Despesa")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Salvar" : "Adicionar") {
                        saveExpense()
                    }
                    .disabled(amountString.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .alert("Nova categoria", isPresented: $showingCustomCategory) {
                TextField("Nome da categoria", text: $customCategory)
                Button("Adicionar") {
                    if !customCategory.trimmingCharacters(in: .whitespaces).isEmpty {
                        category = customCategory.trimmingCharacters(in: .whitespaces)
                    }
                }
                Button("Cancelar", role: .cancel) {}
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func saveExpense() {
        let amount = CurrencyFormatter.decimal(from: amountString)
        guard amount > 0 else { return }

        if let existing = editingTransaction {
            // Editar existente
            existing.date = selectedDate
            existing.amount = amount
            existing.category = category
            existing.paymentMethod = paymentMethod
            existing.notes = notes.isEmpty ? nil : notes
        } else {
            // Nova
            let tx = Transaction(
                date: selectedDate,
                amount: amount,
                category: category,
                paymentMethod: paymentMethod.isEmpty ? nil : paymentMethod,
                notes: notes.isEmpty ? nil : notes
            )
            modelContext.insert(tx)
        }

        Haptics.success()
        try? modelContext.save()
        dismiss()
    }
}

// Chip bonito para categorias
private struct CategoryChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(isSelected ? Color.accentColor : Color(.secondarySystemFill))
                )
                .foregroundStyle(isSelected ? .white : .primary)
        }
        .buttonStyle(.plain)
    }
}
