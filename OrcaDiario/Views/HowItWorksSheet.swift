import SwiftUI

/// Explicação clara e honesta de como o cálculo funciona.
/// Isso constrói confiança como uma boa planilha faz.
struct HowItWorksSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Como o Orçamento Diário é calculado")
                        .font(.title2.bold())
                        .padding(.bottom, 8)

                    Group {
                        explanationBlock(
                            title: "1. Disponível para gastos variáveis",
                            text: "Renda mensal (MEI/Salário) − Despesas fixas e recorrentes ativas − Alocação para Metas/Investimentos = Valor que você pode gastar com o dia a dia."
                        )

                        explanationBlock(
                            title: "2. Orçamento Diário base",
                            text: "Disponível ÷ número de dias do mês atual. Este é o valor 'teórico' que você pode gastar por dia se quiser terminar o mês zerado nas variáveis."
                        )

                        explanationBlock(
                            title: "3. Roll-over (o mais importante)",
                            text: "Se você gasta menos que o diário em um dia, a sobra é somada ao dia seguinte. Se gasta mais, a diferença é descontada. Isso é realista e permite flexibilidade natural."
                        )

                        explanationBlock(
                            title: "4. Restante de hoje",
                            text: "Orçamento diário base + carry-over dos dias anteriores − o que você já gastou hoje."
                        )

                        explanationBlock(
                            title: "5. Projeção de fim de mês",
                            text: "Disponível total − gasto acumulado até agora − (diário × dias que faltam). Mostra se você está dentro ou acima do ritmo."
                        )
                    }

                    Divider()
                        .padding(.vertical, 8)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Dicas de uso")
                            .font(.headline)

                        bullet("Registre despesas no mesmo dia para o roll-over ser preciso.")
                        bullet("Ajuste despesas fixas no Orçamento quando algo mudar (ex: academia cancelada).")
                        bullet("Use a aba Metas para acompanhar quanto já foi para investimentos.")
                        bullet("Exporte CSV periodicamente para cruzar com sua planilha se quiser.")
                    }

                    Text("O OrçaDiário foi feito para replicar a mesma disciplina que você tem na planilha, só que com a experiência nativa e imediata do iPhone.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.top, 12)
                }
                .padding()
            }
            .navigationTitle("Como funciona")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Entendi") { dismiss() }
                }
            }
        }
    }

    private func explanationBlock(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.headline)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("•")
            Text(text)
        }
        .font(.subheadline)
    }
}
