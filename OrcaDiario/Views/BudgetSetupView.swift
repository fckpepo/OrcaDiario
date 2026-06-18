import SwiftUI
import SwiftData

/// Tela de Orçamento: onde o usuário define renda, despesas fixas e metas.
/// Tudo recalcula ao vivo o "Disponível" e "Orçamento Diário".
struct BudgetSetupView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var settingsQuery: [UserSettings]
    @Query(sort: \RecurringExpense.group) private var recurring: [RecurringExpense]

    @State private var incomeInput: String = ""
    @State private var savingsInput: String = ""
    @State private var showingAddRecurring = false
    @State private var showingHowItWorks = false
    @State private var editingExpense: RecurringExpense?

    private var settings: UserSettings {
        if let s = settingsQuery.first {
            return s
        } else {
            let new = UserSettings()
            modelContext.insert(new)
            try? modelContext.save()
            return new
        }
    }

    private var activeFixedTotal: Decimal {
        BudgetCalculator.totalActiveRecurring(recurring)
    }

    private var availableMonthly: Decimal {
        BudgetCalculator.availableForVariableSpending(
            income: settings.monthlyIncome,
            fixedExpenses: activeFixedTotal,
            savingsAllocation: settings.savingsAllocation
        )
    }

    private var dailyBase: Decimal {
        let days = BudgetCalculator.daysInMonth()
        return BudgetCalculator.dailyBaseBudget(available: availableMonthly, daysInMonth: days)
    }

    private var groupedRecurring: [String: [RecurringExpense]] {
        Dictionary(grouping: recurring, by: { $0.group })
    }

    private let groupOrder = ["Faturas", "Contas", "Assinaturas", "Outros"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Preview ao vivo
                    liveSummaryCard

                    // RENDA
                    incomeSection

                    // DESPESAS FIXAS / RECORRENTES
                    recurringSection

                    // METAS / POUPANÇA
                    savingsSection

                    // Explicação
                    explanationButton
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Orçamento")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddRecurring = true
                    } label: {
                        Label("Adicionar", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddRecurring) {
                AddRecurringExpenseSheet()
            }
            .sheet(item: $editingExpense) { expense in
                EditRecurringExpenseSheet(expense: expense)
            }
            .onAppear {
                incomeInput = CurrencyFormatter.decimalString(from: settings.monthlyIncome)
                savingsInput = CurrencyFormatter.decimalString(from: settings.savingsAllocation)
            }
        }
    }

    // MARK: - Preview ao vivo (mais importante)

    private var liveSummaryCard: some View {
        VStack(spacing: 14) {
            Text("Cálculo em tempo real")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 8) {
                HStack {
                    Text("Renda mensal")
                    Spacer()
                    Text(CurrencyFormatter.string(from: settings.monthlyIncome))
                }
                HStack {
                    Text("− Despesas fixas")
                    Spacer()
                    Text(CurrencyFormatter.string(from: activeFixedTotal))
                        .foregroundStyle(.orange)
                }
                HStack {
                    Text("− Metas / Investimentos")
                    Spacer()
                    Text(CurrencyFormatter.string(from: settings.savingsAllocation))
                        .foregroundStyle(.purple)
                }
                Divider()
                HStack {
                    Text("Disponível para gastos diários")
                        .fontWeight(.semibold)
                    Spacer()
                    Text(CurrencyFormatter.string(from: availableMonthly))
                        .font(.title3.bold())
                        .foregroundStyle(.green)
                }
                HStack {
                    Text("Orçamento Diário base")
                        .fontWeight(.medium)
                    Spacer()
                    Text(CurrencyFormatter.string(from: dailyBase))
                        .font(.title2.bold())
                        .foregroundStyle(.primary)
                }
            }
            .font(.subheadline)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color(.systemBackground))
        )
    }

    private var incomeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Renda Mensal (MEI / Salário)", systemImage: "banknote")
                .font(.headline)

            HStack {
                Text("R$")
                    .foregroundStyle(.secondary)
                TextField("0,00", text: $incomeInput)
                    .keyboardType(.decimalPad)
                    .font(.title3)
                    .onChange(of: incomeInput) { _, newVal in
                        let newIncome = CurrencyFormatter.decimal(from: newVal)
                        if newIncome != settings.monthlyIncome {
                            settings.monthlyIncome = newIncome
                            try? modelContext.save()
                        }
                    }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.secondarySystemBackground))
            )

            Text("Principal fonte de renda do mês. Você pode ajustar sempre que necessário.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var recurringSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Despesas Fixas e Recorrentes", systemImage: "repeat.circle")
                    .font(.headline)
                Spacer()
                Text(CurrencyFormatter.string(from: activeFixedTotal))
                    .font(.headline)
                    .foregroundStyle(.orange)
            }

            if recurring.isEmpty {
                ContentUnavailableView("Nenhuma despesa recorrente", systemImage: "list.bullet")
            } else {
                ForEach(groupOrder, id: \.self) { groupName in
                    if let items = groupedRecurring[groupName], !items.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(groupName.uppercased())
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                                .padding(.leading, 4)

                            ForEach(items) { expense in
                                RecurringExpenseRow(
                                    expense: expense,
                                    onToggle: { toggleActive(expense) },
                                    onEdit: { editingExpense = expense },
                                    onDelete: { deleteExpense(expense) }
                                )
                            }
                        }
                    }
                }
            }

            Button {
                showingAddRecurring = true
            } label: {
                Label("Adicionar despesa recorrente", systemImage: "plus.circle")
            }
            .buttonStyle(.bordered)
            .tint(.accentColor)
        }
    }

    private var savingsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Alocação para Metas / Investimentos", systemImage: "target")
                .font(.headline)

            HStack {
                Text("R$")
                    .foregroundStyle(.secondary)
                TextField("0,00", text: $savingsInput)
                    .keyboardType(.decimalPad)
                    .font(.title3)
                    .onChange(of: savingsInput) { _, newVal in
                        let val = CurrencyFormatter.decimal(from: newVal)
                        if val != settings.savingsAllocation {
                            settings.savingsAllocation = val
                            try? modelContext.save()
                        }
                    }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.secondarySystemBackground))
            )

            Text("Valor que você separa todo mês para BTC, CDB, USDT, NEXO etc. Isso é subtraído do disponível para gastos diários.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var explanationButton: some View {
        Button {
            showingHowItWorks = true
        } label: {
            HStack {
                Image(systemName: "questionmark.circle.fill")
                Text("Entenda exatamente como o Orçamento Diário é calculado")
            }
            .font(.footnote)
        }
        .foregroundStyle(.secondary)
        .sheet(isPresented: $showingHowItWorks) {
            HowItWorksSheet()
        }
    }

    // MARK: - Ações

    private func toggleActive(_ expense: RecurringExpense) {
        Haptics.selection()
        expense.isActive.toggle()
        try? modelContext.save()
    }

    private func deleteExpense(_ expense: RecurringExpense) {
        Haptics.warning()
        modelContext.delete(expense)
        try? modelContext.save()
    }
}

// MARK: - Row de despesa recorrente

private struct RecurringExpenseRow: View {
    let expense: RecurringExpense
    let onToggle: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack {
            Button(action: onToggle) {
                Image(systemName: expense.isActive ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(expense.isActive ? .green : .secondary)
                    .font(.title3)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 1) {
                Text(expense.name)
                    .fontWeight(.medium)
                if let note = expense.notes, !note.isEmpty {
                    Text(note)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Text(CurrencyFormatter.string(from: expense.amount))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)

            Menu {
                Button("Editar", action: onEdit)
                Button("Apagar", role: .destructive, action: onDelete)
            } label: {
                Image(systemName: "ellipsis")
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(.tertiarySystemBackground))
        )
    }
}

// MARK: - Sheets de adicionar/editar recorrente

struct AddRecurringExpenseSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var amountStr = ""
    @State private var selectedGroup: ExpenseGroup = .assinaturas

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nome (ex: Netflix, Luz, Seguro)", text: $name)
                    HStack {
                        Text("R$")
                        TextField("0,00", text: $amountStr)
                            .keyboardType(.decimalPad)
                    }
                }

                Section("Grupo") {
                    Picker("Grupo", selection: $selectedGroup) {
                        ForEach(ExpenseGroup.allCases) { g in
                            Label(g.rawValue, systemImage: g.systemImage)
                                .tag(g)
                        }
                    }
                    .pickerStyle(.inline)
                }
            }
            .navigationTitle("Nova Despesa Recorrente")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Adicionar") {
                        save()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func save() {
        let amt = CurrencyFormatter.decimal(from: amountStr)
        let expense = RecurringExpense(
            name: name.trimmingCharacters(in: .whitespaces),
            amount: amt,
            group: selectedGroup.rawValue,
            isActive: true
        )
        modelContext.insert(expense)
        Haptics.success()
        try? modelContext.save()
        dismiss()
    }
}

struct EditRecurringExpenseSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Bindable var expense: RecurringExpense

    @State private var amountStr: String = ""
    @State private var name: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nome", text: $name)
                    HStack {
                        Text("R$")
                        TextField("Valor", text: $amountStr)
                            .keyboardType(.decimalPad)
                    }
                }

                Toggle("Ativa neste mês", isOn: $expense.isActive)
            }
            .navigationTitle("Editar Despesa")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") {
                        save()
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
            .onAppear {
                name = expense.name
                amountStr = CurrencyFormatter.decimalString(from: expense.amount)
            }
        }
    }

    private func save() {
        expense.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        expense.amount = CurrencyFormatter.decimal(from: amountStr)
        Haptics.success()
        try? modelContext.save()
        dismiss()
    }
}
