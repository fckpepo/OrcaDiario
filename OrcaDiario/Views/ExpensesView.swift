import SwiftUI
import SwiftData

/// Lista completa de despesas.
/// Filtros, busca, edição e exclusão com excelente UX.
struct ExpensesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Transaction.date, order: .reverse) private var allTransactions: [Transaction]

    @State private var searchText = ""
    @State private var filterPeriod: PeriodFilter = .thisMonth
    @State private var selectedCategory: String? = nil
    @State private var editingTransaction: Transaction?

    enum PeriodFilter: String, CaseIterable, Identifiable {
        case today = "Hoje"
        case thisWeek = "Esta semana"
        case thisMonth = "Este mês"
        case all = "Todos"

        var id: String { rawValue }
    }

    private var filteredTransactions: [Transaction] {
        var result = allTransactions

        // Período
        let calendar = Calendar.current
        let now = Date()

        switch filterPeriod {
        case .today:
            result = result.filter { calendar.isDateInToday($0.date) }
        case .thisWeek:
            let weekStart = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
            result = result.filter { $0.date >= weekStart }
        case .thisMonth:
            let monthStart = BudgetCalculator.startOfMonth(for: now)
            result = result.filter { $0.date >= monthStart }
        case .all:
            break
        }

        // Categoria
        if let cat = selectedCategory {
            result = result.filter { $0.category == cat }
        }

        // Busca
        if !searchText.isEmpty {
            let q = searchText.lowercased()
            result = result.filter {
                $0.category.lowercased().contains(q) ||
                ($0.notes?.lowercased().contains(q) ?? false) ||
                ($0.paymentMethod?.lowercased().contains(q) ?? false)
            }
        }

        return result
    }

    private var totalFiltered: Decimal {
        filteredTransactions.reduce(0) { $0 + $1.amount }
    }

    private var allCategories: [String] {
        Array(Set(allTransactions.map { $0.category })).sorted()
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Filtros
                filterBar

                if filteredTransactions.isEmpty {
                    ContentUnavailableView(
                        searchText.isEmpty ? "Nenhuma despesa" : "Nada encontrado",
                        systemImage: "magnifyingglass",
                        description: Text(searchText.isEmpty ? "Registre seus primeiros gastos tocando no +" : "Tente ajustar a busca ou filtros")
                    )
                    .frame(maxHeight: .infinity)
                } else {
                    List {
                        // Total do filtro
                        Section {
                            HStack {
                                Text("Total filtrado")
                                Spacer()
                                Text(CurrencyFormatter.string(from: totalFiltered))
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                            }
                        }

                        // Lista agrupada por data relativa
                        ForEach(groupedTransactions, id: \.0) { (dateKey, txs) in
                            Section(header: Text(dateKey)) {
                                ForEach(txs) { tx in
                                    TransactionRow(transaction: tx)
                                        .contentShape(Rectangle())
                                        .onTapGesture {
                                            editingTransaction = tx
                                        }
                                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                            Button(role: .destructive) {
                                                delete(tx)
                                            } label: {
                                                Label("Apagar", systemImage: "trash")
                                            }
                                        }
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Despesas")
            .searchable(text: $searchText, prompt: "Buscar categoria, nota ou pagamento")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        editingTransaction = nil // nova
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(item: $editingTransaction) { tx in
                AddExpenseSheet(transaction: tx)
            }
            .onChange(of: editingTransaction) { _, newValue in
                // Se o usuário abriu para "nova" via toolbar
                if newValue == nil && !searchText.isEmpty {
                    // nada
                }
            }
        }
    }

    private var filterBar: some View {
        VStack(spacing: 8) {
            // Período
            Picker("Período", selection: $filterPeriod) {
                ForEach(PeriodFilter.allCases) { period in
                    Text(period.rawValue).tag(period)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            // Categorias (chips)
            if !allCategories.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        CategoryFilterChip(title: "Todas", isSelected: selectedCategory == nil) {
                            selectedCategory = nil
                        }
                        ForEach(allCategories, id: \.self) { cat in
                            CategoryFilterChip(title: cat, isSelected: selectedCategory == cat) {
                                selectedCategory = (selectedCategory == cat) ? nil : cat
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
        .padding(.vertical, 8)
        .background(Color(.systemGroupedBackground))
    }

    private var groupedTransactions: [(String, [Transaction])] {
        let grouped = Dictionary(grouping: filteredTransactions) { tx in
            DateUtils.relativeDayString(for: tx.date)
        }
        // Ordenar por data real (mais recente primeiro)
        return grouped.keys.sorted { key1, key2 in
            guard let d1 = filteredTransactions.first(where: { DateUtils.relativeDayString(for: $0.date) == key1 })?.date,
                  let d2 = filteredTransactions.first(where: { DateUtils.relativeDayString(for: $0.date) == key2 })?.date else {
                return key1 > key2
            }
            return d1 > d2
        }.map { key in
            (key, grouped[key]!.sorted { $0.date > $1.date })
        }
    }

    private func delete(_ tx: Transaction) {
        Haptics.warning()
        modelContext.delete(tx)
        try? modelContext.save()
    }
}

private struct TransactionRow: View {
    let transaction: Transaction

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(transaction.category)
                    .font(.body.weight(.semibold))

                if let method = transaction.paymentMethod {
                    Text(method)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if let notes = transaction.notes, !notes.isEmpty {
                    Text(notes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(CurrencyFormatter.string(from: transaction.amount))
                    .font(.body.weight(.semibold))

                Text(DateUtils.shortDateFormatter.string(from: transaction.date))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct CategoryFilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(isSelected ? Color.accentColor.opacity(0.15) : Color(.tertiarySystemFill))
                )
                .foregroundStyle(isSelected ? .accentColor : .primary)
        }
        .buttonStyle(.plain)
    }
}
