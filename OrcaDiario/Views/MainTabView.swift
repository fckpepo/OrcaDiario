import SwiftUI

/// Tab bar principal do OrçaDiário.
/// Design limpo, ícones SF Symbols, labels em português brasileiro natural.
struct MainTabView: View {
    @State private var selectedTab: Tab = .inicio

    enum Tab: Int, CaseIterable {
        case inicio, despesas, orcamento, investimentos, relatorios

        var title: String {
            switch self {
            case .inicio: "Início"
            case .despesas: "Despesas"
            case .orcamento: "Orçamento"
            case .investimentos: "Metas"
            case .relatorios: "Relatórios"
            }
        }

        var systemImage: String {
            switch self {
            case .inicio: "house.fill"
            case .despesas: "list.bullet.rectangle.fill"
            case .orcamento: "slider.horizontal.3"
            case .investimentos: "chart.line.uptrend.xyaxis"
            case .relatorios: "chart.pie.fill"
            }
        }
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tag(Tab.inicio)
                .tabItem {
                    Label(Tab.inicio.title, systemImage: Tab.inicio.systemImage)
                }

            ExpensesView()
                .tag(Tab.despesas)
                .tabItem {
                    Label(Tab.despesas.title, systemImage: Tab.despesas.systemImage)
                }

            BudgetSetupView()
                .tag(Tab.orcamento)
                .tabItem {
                    Label(Tab.orcamento.title, systemImage: Tab.orcamento.systemImage)
                }

            InvestmentsView()
                .tag(Tab.investimentos)
                .tabItem {
                    Label(Tab.investimentos.title, systemImage: Tab.investimentos.systemImage)
                }

            ReportsView()
                .tag(Tab.relatorios)
                .tabItem {
                    Label(Tab.relatorios.title, systemImage: Tab.relatorios.systemImage)
                }
        }
        .tint(.accentColor)
        .onAppear {
            // Aparência premium da tab bar
            let appearance = UITabBarAppearance()
            appearance.configureWithDefaultBackground()
            UITabBar.appearance().standardAppearance = appearance
            UITabBar.appearance().scrollEdgeAppearance = appearance
        }
    }
}
