import SwiftUI
import SwiftData
import Charts

/// Tela principal - Início / Dashboard.
/// Foco absoluto em "Restante Hoje" e sensação de controle.
/// Design premium: números grandes, contraste alto, Swift Charts.
struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var transactions: [Transaction]
    @Query private var recurring: [RecurringExpense]
    @Query private var settingsQuery: [UserSettings]
    @Query private var holdings: [InvestmentHolding]

    @State private var showingAddExpense = false
    @State private var showingHowItWorks = false

    private var settings: UserSettings {
        settingsQuery.first ?? UserSettings()
    }

    private var result: DailyBudgetResult {
        BudgetCalculator.computeDailyBudget(
            income: settings.monthlyIncome,
            recurringExpenses: recurring,
            savingsAllocation: settings.savingsAllocation,
            transactions: transactions
        )
    }

    private var totalPortfolioBRL: Decimal {
        holdings.reduce(0) { $0 + $1.totalValueBRL }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    headerSection

                    // === NÚMEROS PRINCIPAIS ===
                    dailyBudgetCard

                    // Progresso do mês
                    monthProgressCard

                    // Resumo rápido
                    quickStatsGrid

                    // Gráficos
                    chartsSection

                    // Gastos recentes + CTA
                    recentTransactionsSection

                    // Rodapé explicativo
                    footerInfo
                }
                .padding(.horizontal)
                .padding(.bottom, 100) // espaço para FAB
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("OrçaDiário")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingHowItWorks = true
                    } label: {
                        Image(systemName: "questionmark.circle")
                    }
                }
            }
            .overlay(alignment: .bottomTrailing) {
                // FAB grande e bonito
                addExpenseFAB
                    .padding(.trailing, 20)
                    .padding(.bottom, 30)
            }
            .sheet(isPresented: $showingAddExpense) {
                AddExpenseSheet()
            }
            .sheet(isPresented: $showingHowItWorks) {
                HowItWorksSheet()
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(DateUtils.formattedMonthYear(Date()))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Bem-vindo de volta")
                    .font(.title3.weight(.semibold))
            }
            Spacer()
            // Mini portfolio
            VStack(alignment: .trailing, spacing: 2) {
                Text("Metas")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(CurrencyFormatter.string(from: totalPortfolioBRL))
                    .font(.headline.weight(.medium))
                    .foregroundStyle(.green)
            }
        }
        .padding(.top, 8)
    }

    // MARK: - Card principal do dia (o mais importante do app)

    private var dailyBudgetCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Orçamento Diário", systemImage: "calendar")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(CurrencyFormatter.string(from: result.dailyBase))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            // RESTANTE HOJE - o número heróico
            VStack(alignment: .leading, spacing: 6) {
                Text("Restante hoje")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Text(CurrencyFormatter.string(from: result.remainingToday))
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .foregroundStyle(result.isOverspentToday ? .red : .primary)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
            }

            // Indicador de carry + status
            HStack(spacing: 12) {
                if result.carryOver != 0 {
                    Label {
                        Text("\(result.carryOver >= 0 ? "+" : "")\(CurrencyFormatter.string(from: result.carryOver)) de sobra")
                            .font(.caption.weight(.medium))
                    } icon: {
                        Image(systemName: result.carryOver >= 0 ? "arrow.down.circle.fill" : "arrow.up.circle.fill")
                    }
                    .foregroundStyle(result.carryOver >= 0 ? .green : .orange)
                    .font(.caption)
                }

                Spacer()

                if result.spentToday > 0 {
                    Text("Gasto hoje: \(CurrencyFormatter.string(from: result.spentToday))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.06), radius: 12, x: 0, y: 4)
        )
    }

    // MARK: - Progresso do mês

    private var monthProgressCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Progresso do mês")
                    .font(.headline)
                Spacer()
                Text("Dia \(result.dayOfMonth) de \(result.daysInMonth)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            ProgressView(value: result.monthProgress)
                .tint(.accentColor)
                .scaleEffect(y: 1.6)

            HStack {
                Text("\(Int(result.monthProgress * 100))%")
                    .font(.caption.weight(.semibold))

                Spacer()

                if result.daysRemaining > 0 {
                    Text("\(result.daysRemaining) dias restantes")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Último dia")
                        .font(.caption.bold())
                        .foregroundStyle(.orange)
                }
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(.secondarySystemBackground))
        )
    }

    // MARK: - Grid de resumo rápido

    private var quickStatsGrid: some View {
        LazyVGrid(columns: [.init(.flexible()), .init(.flexible())], spacing: 12) {
            StatCard(
                title: "Renda mensal",
                value: CurrencyFormatter.string(from: result.monthlyIncome),
                icon: "arrow.down.circle",
                color: .green
            )

            StatCard(
                title: "Despesas fixas",
                value: CurrencyFormatter.string(from: result.totalFixedExpenses),
                icon: "repeat",
                color: .orange
            )

            StatCard(
                title: "Disponível mês",
                value: CurrencyFormatter.string(from: result.availableMonthly),
                icon: "wallet.pass",
                color: .blue
            )

            StatCard(
                title: "Gasto total mês",
                value: CurrencyFormatter.string(from: result.totalSpentThisMonth),
                icon: "creditcard",
                color: .red
            )
        }
    }

    // MARK: - Gráficos

    private var chartsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Visão do mês")
                .font(.headline)
                .padding(.leading, 4)

            // Pizza de categorias
            categoryPieChart

            // Barras diárias vs orçamento
            dailySpendChart
        }
    }

    private var categoryPieChart: some View {
        let breakdown = BudgetCalculator.categoryBreakdown(transactions: transactions)

        return Group {
            if breakdown.isEmpty {
                emptyMiniChartPlaceholder(text: "Adicione despesas para ver o breakdown")
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Gastos por categoria")
                        .font(.subheadline.weight(.medium))
                        .padding(.leading, 4)

                    Chart(breakdown, id: \.category) { item in
                        SectorMark(
                            angle: .value("Valor", NSDecimalNumber(decimal: item.amount).doubleValue),
                            innerRadius: .ratio(0.55),
                            angularInset: 2
                        )
                        .foregroundStyle(by: .value("Categoria", item.category))
                        .annotation(position: .overlay) {
                            if item.amount > 50 {
                                Text(CurrencyFormatter.decimalString(from: item.amount))
                                    .font(.caption2.bold())
                                    .foregroundStyle(.white)
                            }
                        }
                    }
                    .frame(height: 180)
                    .chartLegend(position: .bottom, alignment: .center, spacing: 12)
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 18)
                        .fill(Color(.systemBackground))
                )
            }
        }
    }

    private var dailySpendChart: some View {
        let series = BudgetCalculator.dailySpendSeries(transactions: transactions)
        let dailyBase = result.dailyBase

        return VStack(alignment: .leading, spacing: 10) {
            Text("Gasto diário vs Orçamento")
                .font(.subheadline.weight(.medium))
                .padding(.leading, 4)

            Chart {
                // Linha de orçamento diário
                ForEach(series, id: \.day) { point in
                    RuleMark(
                        y: .value("Orçamento", NSDecimalNumber(decimal: dailyBase).doubleValue)
                    )
                    .foregroundStyle(.green.opacity(0.4))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    .annotation(position: .topTrailing) {
                        Text("Meta diária")
                            .font(.caption2)
                            .foregroundStyle(.green)
                    }
                }

                // Barras de gasto
                ForEach(series, id: \.day) { point in
                    BarMark(
                        x: .value("Dia", point.day),
                        y: .value("Gasto", NSDecimalNumber(decimal: point.amount).doubleValue)
                    )
                    .foregroundStyle(point.amount > dailyBase ? .red : .blue)
                    .cornerRadius(3)
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: 5)) { _ in
                    AxisGridLine()
                    AxisTick()
                    AxisValueLabel()
                }
            }
            .frame(height: 160)
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color(.systemBackground))
            )
        }
    }

    private func emptyMiniChartPlaceholder(text: String) -> some View {
        RoundedRectangle(cornerRadius: 18)
            .fill(Color(.secondarySystemBackground))
            .frame(height: 140)
            .overlay {
                VStack(spacing: 8) {
                    Image(systemName: "chart.pie")
                        .font(.title2)
                        .foregroundStyle(.tertiary)
                    Text(text)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
    }

    // MARK: - Recentes

    private var recentTransactionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Últimas despesas")
                    .font(.headline)
                Spacer()
                NavigationLink("Ver todas") {
                    ExpensesView()
                }
                .font(.subheadline)
            }

            let recent = Array(transactions
                .sorted { $0.date > $1.date }
                .prefix(4))

            if recent.isEmpty {
                ContentUnavailableView(
                    "Sem despesas registradas",
                    systemImage: "list.bullet",
                    description: Text("Toque no botão + para começar")
                )
                .frame(height: 120)
            } else {
                VStack(spacing: 1) {
                    ForEach(recent) { tx in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(tx.category)
                                    .font(.subheadline.weight(.medium))
                                Text(DateUtils.relativeDayString(for: tx.date))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(CurrencyFormatter.string(from: tx.amount))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                        }
                        .padding(.vertical, 10)
                        .padding(.horizontal, 14)
                        .background(Color(.systemBackground))

                        if tx != recent.last {
                            Divider().padding(.leading, 14)
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    // MARK: - FAB

    private var addExpenseFAB: some View {
        Button {
            Haptics.impactMedium()
            showingAddExpense = true
        } label: {
            ZStack {
                Circle()
                    .fill(Color.accentColor)
                    .frame(width: 64, height: 64)
                    .shadow(color: .accentColor.opacity(0.3), radius: 10, x: 0, y: 6)

                Image(systemName: "plus")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Adicionar despesa")
    }

    private var footerInfo: some View {
        Button {
            showingHowItWorks = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "info.circle")
                Text("Como o orçamento diário é calculado")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.top, 8)
    }
}

// MARK: - Componentes auxiliares

private struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Spacer()
            }
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
        )
    }
}
