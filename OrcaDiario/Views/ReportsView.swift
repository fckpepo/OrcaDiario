import SwiftUI
import SwiftData

/// Relatórios e exportação.
/// Mostra breakdowns, totais e permite exportar CSV fiel ao que uma planilha faria.
struct ReportsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Transaction.date, order: .reverse) private var allTransactions: [Transaction]
    @Query private var settingsQuery: [UserSettings]
    @Query private var recurring: [RecurringExpense]

    @State private var exportURL: URL?
    @State private var showingShare = false

    private var settings: UserSettings {
        settingsQuery.first ?? UserSettings()
    }

    private var currentMonthTransactions: [Transaction] {
        BudgetCalculator.filteredMonthTransactions(allTransactions)
    }

    private var totalSpentThisMonth: Decimal {
        currentMonthTransactions.reduce(0) { $0 + $1.amount }
    }

    private var categoryData: [(String, Decimal)] {
        BudgetCalculator.categoryBreakdown(transactions: allTransactions)
    }

    private var availableThisMonth: Decimal {
        let fixed = BudgetCalculator.totalActiveRecurring(recurring)
        return BudgetCalculator.availableForVariableSpending(
            income: settings.monthlyIncome,
            fixedExpenses: fixed,
            savingsAllocation: settings.savingsAllocation
        )
    }

    private var remainingAtEndProjected: Decimal {
        let result = BudgetCalculator.computeDailyBudget(
            income: settings.monthlyIncome,
            recurringExpenses: recurring,
            savingsAllocation: settings.savingsAllocation,
            transactions: allTransactions
        )
        return result.projectedEndOfMonthRemaining
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Cabeçalho do mês
                    VStack {
                        Text(DateUtils.formattedMonthYear(Date()))
                            .font(.title2.bold())
                        Text("Resumo do mês atual")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top)

                    // Cards de resumo
                    VStack(spacing: 12) {
                        ReportMetric(
                            label: "Gasto variável este mês",
                            value: CurrencyFormatter.string(from: totalSpentThisMonth),
                            color: .red
                        )
                        ReportMetric(
                            label: "Disponível (variável)",
                            value: CurrencyFormatter.string(from: availableThisMonth),
                            color: .green
                        )
                        ReportMetric(
                            label: "Restante projetado fim do mês",
                            value: CurrencyFormatter.string(from: remainingAtEndProjected),
                            color: remainingAtEndProjected >= 0 ? .green : .red
                        )
                    }

                    // Breakdown por categoria
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Gastos por categoria")
                            .font(.headline)
                            .padding(.leading, 4)

                        if categoryData.isEmpty {
                            Text("Sem dados ainda.")
                                .foregroundStyle(.secondary)
                                .padding()
                        } else {
                            ForEach(categoryData, id: \.0) { cat, amount in
                                HStack {
                                    Text(cat)
                                    Spacer()
                                    Text(CurrencyFormatter.string(from: amount))
                                        .fontWeight(.medium)
                                }
                                .padding(.vertical, 6)
                                .padding(.horizontal, 12)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color(.tertiarySystemBackground))
                                )
                            }
                        }
                    }

                    // Ações
                    VStack(spacing: 12) {
                        Button {
                            exportCSV()
                        } label: {
                            Label("Exportar CSV deste mês", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.accentColor)

                        Text("O CSV pode ser aberto no Numbers, Excel ou Google Sheets.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 12)
                }
                .padding()
            }
            .navigationTitle("Relatórios")
            .sheet(isPresented: $showingShare) {
                if let url = exportURL {
                    ShareSheet(activityItems: [url])
                }
            }
        }
    }

    private func exportCSV() {
        let txs = currentMonthTransactions.sorted { $0.date < $1.date }

        var csv = "Data,Categoria,Valor (R$),Método de Pagamento,Notas\n"

        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "pt_BR")
        dateFormatter.dateFormat = "yyyy-MM-dd"

        for tx in txs {
            let dateStr = dateFormatter.string(from: tx.date)
            let amountStr = NSDecimalNumber(decimal: tx.amount).stringValue.replacingOccurrences(of: ".", with: ",")
            let method = tx.paymentMethod ?? ""
            let note = (tx.notes ?? "").replacingOccurrences(of: "\"", with: "\"\"")

            let line = "\(dateStr),\"\(tx.category)\",\(amountStr),\"\(method)\",\"\(note)\"\n"
            csv += line
        }

        // Salvar temporariamente
        let fileName = "OrcaDiario_\(DateUtils.formattedMonthYear(Date()).replacingOccurrences(of: " ", with: "_")).csv"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

        do {
            try csv.write(to: url, atomically: true, encoding: .utf8)
            exportURL = url
            showingShare = true
            Haptics.success()
        } catch {
            Haptics.error()
            print("Erro exportando CSV: \(error)")
        }
    }
}

private struct ReportMetric: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
            Spacer()
            Text(value)
                .font(.title3.bold())
                .foregroundStyle(color)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.systemBackground))
        )
    }
}

// ShareSheet para UIActivityViewController
private struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
