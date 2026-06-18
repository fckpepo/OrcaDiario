import SwiftUI
import SwiftData

/// Tela de Investimentos / Metas.
/// Replica a seção METAS/RESERVAS/BTC da planilha.
/// Tudo manual (sem API) como no original.
struct InvestmentsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var holdings: [InvestmentHolding]
    @Query private var settingsQuery: [UserSettings]

    @State private var showingAddHolding = false
    @State private var editingHolding: InvestmentHolding?
    @State private var showingRates = false

    private var settings: UserSettings {
        settingsQuery.first ?? UserSettings()
    }

    private var totalPortfolio: Decimal {
        holdings.reduce(0) { $0 + $1.totalValueBRL }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Total
                    VStack(spacing: 6) {
                        Text("Patrimônio em Metas")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(CurrencyFormatter.string(from: totalPortfolio))
                            .font(.system(size: 42, weight: .bold, design: .rounded))
                            .foregroundStyle(.green)
                    }
                    .padding(.top, 8)

                    // Taxas de referência (editáveis)
                    ratesCard

                    // Lista de holdings
                    holdingsSection
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Metas & Investimentos")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddHolding = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button("Taxas") {
                        showingRates = true
                    }
                }
            }
            .sheet(isPresented: $showingAddHolding) {
                AddEditHoldingSheet()
            }
            .sheet(item: $editingHolding) { holding in
                AddEditHoldingSheet(existing: holding)
            }
            .sheet(isPresented: $showingRates) {
                RatesEditorSheet()
            }
        }
    }

    private var ratesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Taxas de referência (manuais)", systemImage: "arrow.triangle.2.circlepath")
                .font(.headline)

            VStack(spacing: 8) {
                RateRow(label: "USD → BRL", value: settings.usdToBrl) {
                    showingRates = true
                }
                RateRow(label: "BTC → BRL", value: settings.btcToBrl) {
                    showingRates = true
                }
                RateRow(label: "NEXO → BRL", value: settings.nexoToBrl) {
                    showingRates = true
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(.secondarySystemBackground))
            )

            Text("Atualize manualmente como você faz na planilha. Última atualização: \(settings.formattedLastUpdate)")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private var holdingsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Suas posições")
                .font(.headline)
                .padding(.leading, 4)

            if holdings.isEmpty {
                ContentUnavailableView(
                    "Nenhuma meta registrada",
                    systemImage: "chart.line.uptrend.xyaxis",
                    description: Text("Adicione seus investimentos (BTC, CDB, USDT...)")
                )
            } else {
                VStack(spacing: 8) {
                    ForEach(holdings) { holding in
                        HoldingRow(holding: holding) {
                            editingHolding = holding
                        } onDelete: {
                            delete(holding)
                        }
                    }
                }
            }

            Button {
                showingAddHolding = true
            } label: {
                Label("Adicionar posição", systemImage: "plus.circle.fill")
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
            .padding(.top, 8)
        }
    }

    private func delete(_ holding: InvestmentHolding) {
        Haptics.warning()
        modelContext.delete(holding)
        try? modelContext.save()
    }
}

private struct RateRow: View {
    let label: String
    let value: Decimal
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(label)
                Spacer()
                Text(CurrencyFormatter.decimalString(from: value))
                    .fontWeight(.semibold)
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .buttonStyle(.plain)
    }
}

private struct HoldingRow: View {
    let holding: InvestmentHolding
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(holding.name)
                    .fontWeight(.semibold)
                Text("\(holding.assetType) • \(NSDecimalNumber(decimal: holding.quantity).doubleValue, specifier: "%.4f")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(CurrencyFormatter.string(from: holding.totalValueBRL))
                    .font(.headline)
                Text("@ \(CurrencyFormatter.decimalString(from: holding.unitPriceBRL))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Menu {
                Button("Editar", action: onEdit)
                Button("Remover", role: .destructive, action: onDelete)
            } label: {
                Image(systemName: "ellipsis.circle")
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.systemBackground))
        )
    }
}

// MARK: - Add / Edit Holding

struct AddEditHoldingSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var existing: InvestmentHolding?

    @State private var name = ""
    @State private var assetType = "BTC"
    @State private var quantityStr = ""
    @State private var priceStr = ""

    private let assetTypes = ["BTC", "USDT", "NEXO", "CDB", "Renda Fixa", "Outro"]

    var isEditing: Bool { existing != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("Posição") {
                    TextField("Nome (ex: Bitcoin, CDB Banco X)", text: $name)
                    Picker("Tipo", selection: $assetType) {
                        ForEach(assetTypes, id: \.self) { Text($0).tag($0) }
                    }
                }

                Section("Quantidade e Preço") {
                    HStack {
                        Text("Quantidade")
                        Spacer()
                        TextField("0", text: $quantityStr)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text("Preço unit. (R$)")
                        Spacer()
                        TextField("0,00", text: $priceStr)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                }

                if let total = computedTotal {
                    Section {
                        HStack {
                            Text("Valor total")
                            Spacer()
                            Text(CurrencyFormatter.string(from: total))
                                .bold()
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "Editar Posição" : "Nova Posição")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Salvar" : "Adicionar") { save() }
                        .disabled(name.isEmpty)
                }
            }
            .onAppear(perform: loadExisting)
        }
    }

    private var computedTotal: Decimal? {
        let q = CurrencyFormatter.decimal(from: quantityStr)
        let p = CurrencyFormatter.decimal(from: priceStr)
        return (q > 0 && p > 0) ? q * p : nil
    }

    private func loadExisting() {
        guard let h = existing else { return }
        name = h.name
        assetType = h.assetType
        quantityStr = CurrencyFormatter.decimalString(from: h.quantity)
        priceStr = CurrencyFormatter.decimalString(from: h.unitPriceBRL)
    }

    private func save() {
        let qty = CurrencyFormatter.decimal(from: quantityStr)
        let price = CurrencyFormatter.decimal(from: priceStr)

        if let h = existing {
            h.name = name
            h.assetType = assetType
            h.quantity = qty
            h.unitPriceBRL = price
        } else {
            let new = InvestmentHolding(
                name: name,
                assetType: assetType,
                quantity: qty,
                unitPriceBRL: price
            )
            modelContext.insert(new)
        }

        Haptics.success()
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Editor de Taxas (Rates)

struct RatesEditorSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var settingsQuery: [UserSettings]

    @State private var usd = ""
    @State private var btc = ""
    @State private var nexo = ""

    private var settings: UserSettings? {
        settingsQuery.first
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Taxas manuais (como na planilha)") {
                    rateField(label: "USD / BRL", binding: $usd)
                    rateField(label: "BTC / BRL", binding: $btc)
                    rateField(label: "NEXO / BRL", binding: $nexo)
                }

                Section {
                    Text("Esses valores são usados para calcular o valor em reais das suas posições em Metas. Atualize sempre que trocar na sua planilha.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Editar Taxas")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") { saveRates() }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fechar") { dismiss() }
                }
            }
            .onAppear {
                if let s = settings {
                    usd = CurrencyFormatter.decimalString(from: s.usdToBrl)
                    btc = CurrencyFormatter.decimalString(from: s.btcToBrl)
                    nexo = CurrencyFormatter.decimalString(from: s.nexoToBrl)
                }
            }
        }
    }

    private func rateField(label: String, binding: Binding<String>) -> some View {
        HStack {
            Text(label)
            Spacer()
            TextField("0,00", text: binding)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 120)
        }
    }

    private func saveRates() {
        guard let s = settings else { return }
        s.usdToBrl = CurrencyFormatter.decimal(from: usd)
        s.btcToBrl = CurrencyFormatter.decimal(from: btc)
        s.nexoToBrl = CurrencyFormatter.decimal(from: nexo)
        s.lastRatesUpdate = Date()

        Haptics.success()
        try? modelContext.save()
        dismiss()
    }
}
