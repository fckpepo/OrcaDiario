import SwiftUI
import SwiftData

@main
struct OrcaDiarioApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Transaction.self,
            RecurringExpense.self,
            InvestmentHolding.self,
            UserSettings.self
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Falha ao criar ModelContainer: \(error)")
        }
    }()

    @State private var hasSeeded = false

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .modelContainer(sharedModelContainer)
                .onAppear {
                    seedDefaultDataIfNeeded(context: sharedModelContainer.mainContext)
                }
        }
    }

    // MARK: - Seed de dados iniciais (baseado na planilha fornecida)

    private func seedDefaultDataIfNeeded(context: ModelContext) {
        // Verificar se já temos configurações
        let settingsDescriptor = FetchDescriptor<UserSettings>()
        if let existingSettings = try? context.fetch(settingsDescriptor).first {
            // Já semeado anteriormente
            return
        }

        // Criar configurações padrão
        let settings = UserSettings(
            monthlyIncome: 7754.35,
            savingsAllocation: 350.00,
            usdToBrl: 5.19,
            btcToBrl: 10105.46,
            nexoToBrl: 6.96
        )
        context.insert(settings)

        // Despesas recorrentes fiéis à planilha original (valores aproximados)
        let defaultExpenses: [(name: String, amount: Decimal, group: String)] = [
            // CONTAS
            ("Luz", 225.00, "Contas"),
            ("Gás", 225.00, "Contas"),

            // ASSINATURAS
            ("Contador", 101.92, "Assinaturas"),
            ("Academia", 132.44, "Assinaturas"),
            ("YouTube", 26.95, "Assinaturas"),
            ("Mercado Livre", 27.99, "Assinaturas"),
            ("Apple", 99.90, "Assinaturas"),
            ("Vivo Easy", 40.00, "Assinaturas"),
            ("Seguro Carro", 122.90, "Assinaturas"),
            ("Seguro Cel", 121.98, "Assinaturas"),
            ("VPN", 29.90, "Assinaturas"),
            ("DAS/MEI", 80.90, "Assinaturas"),

            // FATURAS (exemplos da planilha, deixados inativos por padrão)
            ("Nubank", 0.00, "Faturas"),
            ("Sofisa", 0.00, "Faturas"),
            ("Santander", 0.00, "Faturas")
        ]

        for item in defaultExpenses {
            let expense = RecurringExpense(
                name: item.name,
                amount: item.amount,
                group: item.group,
                isActive: item.amount > 0   // só ativa as que têm valor real
            )
            context.insert(expense)
        }

        // Holdings de exemplo da planilha (METAS)
        let holdings: [(name: String, type: String, qty: Decimal, price: Decimal)] = [
            ("Bitcoin (BTC)", "BTC", 0.03117245, 10105.46),
            ("BTC CEX", "BTC", 0.14008535, 10105.46),
            ("NEXO", "NEXO", 1560.23, 6.96),
            ("USDT", "USDT", 1480.65, 5.19),
            ("CDB", "Renda Fixa", 1.0, 10470.65)
        ]

        for h in holdings {
            let holding = InvestmentHolding(
                name: h.name,
                assetType: h.type,
                quantity: h.qty,
                unitPriceBRL: h.price
            )
            context.insert(holding)
        }

        // Algumas transações de exemplo para o mês atual (para demo imediata)
        let today = Date()
        let calendar = Calendar.current

        let sampleTransactions: [(daysAgo: Int, amount: Decimal, cat: String, method: String, note: String?)] = [
            (0, 42.50, "Mercado", "Pix", "Padaria + frutas"),
            (0, 18.90, "Transporte", "Pix", "Uber"),
            (1, 35.00, "Alimentação", "Cartão de Crédito", "Almoço"),
            (2, 120.00, "Academia", "Pix", nil),
            (3, 55.75, "Outros", "Dinheiro", "Farmácia"),
            (4, 29.90, "Assinaturas", "Cartão de Crédito", "Streaming extra"),
        ]

        for sample in sampleTransactions {
            if let txDate = calendar.date(byAdding: .day, value: -sample.daysAgo, to: today) {
                let tx = Transaction(
                    date: txDate,
                    amount: sample.amount,
                    category: sample.cat,
                    paymentMethod: sample.method,
                    notes: sample.note
                )
                context.insert(tx)
            }
        }

        try? context.save()
    }
}
