import Foundation

/// Serviço puro com toda a lógica de orçamento diário.
/// Replicado fielmente da planilha + lógica avançada de "orçamento diário com roll-over".
/// Todos os cálculos usam Decimal. Sem side effects.
struct BudgetCalculator {

    // MARK: - Constantes / Helpers de data

    static let calendar = Calendar.current
    static let brLocale = Locale(identifier: "pt_BR")

    /// Retorna o primeiro dia do mês para uma data (normalizado para 00:00)
    static func startOfMonth(for date: Date = Date()) -> Date {
        let components = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: components) ?? date
    }

    static func endOfMonth(for date: Date = Date()) -> Date {
        var comps = DateComponents()
        comps.month = 1
        comps.second = -1
        return calendar.date(byAdding: comps, to: startOfMonth(for: date)) ?? date
    }

    static func daysInMonth(for date: Date = Date()) -> Int {
        calendar.range(of: .day, in: .month, for: date)?.count ?? 30
    }

    static func currentDayOfMonth(for date: Date = Date()) -> Int {
        calendar.component(.day, from: date)
    }

    static func daysRemainingIncludingToday(for date: Date = Date()) -> Int {
        let dim = daysInMonth(for: date)
        let day = currentDayOfMonth(for: date)
        return dim - day + 1
    }

    static func daysRemainingAfterToday(for date: Date = Date()) -> Int {
        max(0, daysInMonth(for: date) - currentDayOfMonth(for: date))
    }

    // MARK: - Cálculos mensais base

    /// Soma de todas as despesas recorrentes ativas.
    static func totalActiveRecurring(_ expenses: [RecurringExpense]) -> Decimal {
        expenses.filter { $0.isActive }.reduce(0) { $0 + $1.amount }
    }

    /// Disponível para gastos variáveis/daily no mês.
    static func availableForVariableSpending(
        income: Decimal,
        fixedExpenses: Decimal,
        savingsAllocation: Decimal
    ) -> Decimal {
        income - fixedExpenses - savingsAllocation
    }

    /// Orçamento diário base (sem roll-over ainda).
    static func dailyBaseBudget(available: Decimal, daysInMonth: Int) -> Decimal {
        guard daysInMonth > 0 else { return 0 }
        return available / Decimal(daysInMonth)
    }

    // MARK: - Lógica principal de HOJE com ROLL-OVER

    /// Calcula todos os números importantes para o "orçamento de hoje".
    /// Esta é a função coração do app.
    static func computeDailyBudget(
        income: Decimal,
        recurringExpenses: [RecurringExpense],
        savingsAllocation: Decimal,
        transactions: [Transaction],
        referenceDate: Date = Date()
    ) -> DailyBudgetResult {

        let activeFixed = totalActiveRecurring(recurringExpenses)
        let availableMonthly = availableForVariableSpending(
            income: income,
            fixedExpenses: activeFixed,
            savingsAllocation: savingsAllocation
        )

        let dim = daysInMonth(for: referenceDate)
        let dailyBase = dailyBaseBudget(available: availableMonthly, daysInMonth: dim)

        // Filtrar transações do mês atual
        let monthStart = startOfMonth(for: referenceDate)
        let monthEnd = endOfMonth(for: referenceDate)

        let monthTransactions = transactions.filter { tx in
            tx.date >= monthStart && tx.date <= monthEnd
        }

        let todayStart = calendar.startOfDay(for: referenceDate)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: todayStart)!

        let spentToday = monthTransactions
            .filter { $0.date >= todayStart && $0.date < tomorrow }
            .reduce(0) { $0 + $1.amount }

        let spentBeforeToday = monthTransactions
            .filter { $0.date < todayStart }
            .reduce(0) { $0 + $1.amount }

        let dayOfMonth = currentDayOfMonth(for: referenceDate)
        let budgetedUpToYesterday = dailyBase * Decimal(max(0, dayOfMonth - 1))

        // ROLL-OVER: sobra ou dívida dos dias anteriores
        let carryOver = budgetedUpToYesterday - spentBeforeToday

        // Orçamento efetivo de hoje (base + carry)
        let availableToday = dailyBase + carryOver

        // Restante para gastar hoje
        let remainingToday = availableToday - spentToday

        // Totais do mês
        let totalSpentThisMonth = spentToday + spentBeforeToday

        // Dias que faltam após hoje
        let remainingDays = daysRemainingAfterToday(for: referenceDate)

        // Projeção de restante no fim do mês
        // (se continuar gastando exatamente o dailyBase nos dias restantes)
        let projectedEndRemaining = availableMonthly - totalSpentThisMonth - (dailyBase * Decimal(remainingDays))

        // Progresso do mês (0...1)
        let monthProgress = Double(dayOfMonth) / Double(max(1, dim))

        return DailyBudgetResult(
            monthlyIncome: income,
            totalFixedExpenses: activeFixed,
            savingsAllocation: savingsAllocation,
            availableMonthly: availableMonthly,
            daysInMonth: dim,
            dayOfMonth: dayOfMonth,
            dailyBase: dailyBase,

            spentToday: spentToday,
            spentBeforeToday: spentBeforeToday,
            carryOver: carryOver,
            availableToday: availableToday,
            remainingToday: remainingToday,

            totalSpentThisMonth: totalSpentThisMonth,
            projectedEndOfMonthRemaining: projectedEndRemaining,
            daysRemaining: remainingDays,
            monthProgress: monthProgress
        )
    }

    // MARK: - Agregações para gráficos e relatórios

    /// Gasto total por categoria neste mês.
    static func categoryBreakdown(
        transactions: [Transaction],
        referenceDate: Date = Date()
    ) -> [(category: String, amount: Decimal)] {
        let monthTx = filteredMonthTransactions(transactions, referenceDate: referenceDate)
        let grouped = Dictionary(grouping: monthTx, by: { $0.category })

        return grouped.map { (cat, txs) in
            (category: cat, amount: txs.reduce(0) { $0 + $1.amount })
        }
        .sorted { $0.amount > $1.amount }
    }

    /// Gasto por dia do mês (para gráfico de barras).
    static func dailySpendSeries(
        transactions: [Transaction],
        referenceDate: Date = Date()
    ) -> [(day: Int, amount: Decimal)] {
        let monthTx = filteredMonthTransactions(transactions, referenceDate: referenceDate)
        let grouped = Dictionary(grouping: monthTx) { tx in
            calendar.component(.day, from: tx.date)
        }

        let dim = daysInMonth(for: referenceDate)
        return (1...dim).map { day in
            let amount = grouped[day]?.reduce(0) { $0 + $1.amount } ?? 0
            return (day: day, amount: amount)
        }
    }

    static func filteredMonthTransactions(
        _ transactions: [Transaction],
        referenceDate: Date = Date()
    ) -> [Transaction] {
        let start = startOfMonth(for: referenceDate)
        let end = endOfMonth(for: referenceDate)
        return transactions.filter { $0.date >= start && $0.date <= end }
    }

    /// Total gasto no mês (helper)
    static func totalSpentInMonth(_ transactions: [Transaction], date: Date = Date()) -> Decimal {
        filteredMonthTransactions(transactions, referenceDate: date)
            .reduce(0) { $0 + $1.amount }
    }
}

// MARK: - Resultado tipado (bonito para View)

struct DailyBudgetResult: Equatable {
    let monthlyIncome: Decimal
    let totalFixedExpenses: Decimal
    let savingsAllocation: Decimal
    let availableMonthly: Decimal
    let daysInMonth: Int
    let dayOfMonth: Int
    let dailyBase: Decimal

    // Hoje
    let spentToday: Decimal
    let spentBeforeToday: Decimal
    let carryOver: Decimal
    let availableToday: Decimal
    let remainingToday: Decimal

    // Mês
    let totalSpentThisMonth: Decimal
    let projectedEndOfMonthRemaining: Decimal
    let daysRemaining: Int
    let monthProgress: Double

    // Conveniências
    var isOverspentToday: Bool { remainingToday < 0 }
    var isOnTrack: Bool { projectedEndOfMonthRemaining >= 0 }

    var remainingTodayColorHint: String {
        if remainingToday < 0 { return "vermelho" }
        if remainingToday < dailyBase * 0.3 { return "amarelo" }
        return "verde"
    }
}
