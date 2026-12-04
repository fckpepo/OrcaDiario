# OrçaDiário

**OrçaDiário** — Orçamento diário premium para brasileiros. Um app nativo SwiftUI que replica fielmente a lógica de planejamento mensal e orçamento diário de planilhas avançadas de controle financeiro (como a planilha de referência fornecida).

- Focado em iOS 18.0+ (otimizado para iOS 26+ APIs quando disponíveis)
- 100% offline, SwiftData
- Formatação brasileira perfeita (R$, DD/MM/YYYY, pt-BR)
- Cálculos com `Decimal` (sem problemas de ponto flutuante)
- Swift Charts bonitos
- Experiência nativa e deliciosa

## Como criar e rodar no Xcode (passo a passo)

1. Abra o Xcode (Xcode 16+ recomendado).

2. **File > New > Project**
   - iOS → App
   - **Product Name:** `OrçaDiário`
   - Interface: **SwiftUI**
   - **Storage:** **SwiftData**
   - Minimum iOS: **18.0**

3. Salve dentro de `~/Developer/OrcaDiario`.

4. Delete os arquivos gerados pelo template (`ContentView.swift`, `Item.swift` etc).

5. Arraste a pasta inteira `OrcaDiario/` (contendo Models, Views, Services...) para o projeto, ou use "Add Files".

6. Defina:
   - Deployment Target = iOS 18.0
   - Accent Color (recomendado): esmeralda (#10B981)

7. Run (⌘R) em simulador ou iPhone.

Veja o arquivo `OrcaDiario/README-QUICKSTART.md` para passos ainda mais detalhados.

O app vem com dados semente baseados na planilha (renda MEI ~R$ 7.754,35, despesas fixas da planilha, holdings de exemplo).

## Estrutura do Projeto

```
OrcaDiario/
├── OrcaDiarioApp.swift          # @main + modelContainer + seed
├── Models/
│   ├── Transaction.swift
│   ├── RecurringExpense.swift
│   ├── InvestmentHolding.swift
│   └── UserSettings.swift
├── Services/
│   └── BudgetCalculator.swift   # O CORAÇÃO — toda a lógica diária
├── Views/
│   ├── DashboardView.swift      # Início (principal)
│   ├── ExpensesView.swift       # Despesas
│   ├── BudgetSetupView.swift    # Orçamento
│   ├── InvestmentsView.swift    # Investimentos / Metas
│   ├── ReportsView.swift        # Relatórios
│   └── Components/
│       ├── CurrencyInput.swift
│       ├── CategoryPicker.swift
│       ├── ...
├── Utilities/
│   ├── CurrencyFormatter.swift
│   ├── DateUtils.swift
│   └── Haptics.swift
├── Resources/
│   └── (imagens / cores se necessário)
└── README.md
```

## Lógica de Orçamento Diário Replicada (exatamente como descrito)

- Renda mensal (principalmente MEI/Salário) + possibilidade de outras (MVP: campo único editável)
- Despesas Fixas + Recorrentes categorizadas (FATURAS, CONTAS, ASSINATURAS + custom)
- Alocação para Metas/Investimentos (valor fixo)
- **Disponível para Gastos Variáveis/Diários** = Renda − Fixas − Metas
- **Orçamento Diário base** = Disponível ÷ dias do mês atual
- **Gastos de hoje**
- **Restante hoje** = (orçamento diário + sobra dos dias anteriores) − gasto hoje
- Roll-over inteligente: sobra (ou dívida) de dias anteriores carrega para hoje
- Total gasto no mês
- Restante projetado fim do mês (baseado no ritmo atual)
- Dias restantes + barra de progresso
- Indicador "Dinheiro que ainda posso gastar hoje"

Tudo recalcula em tempo real conforme você adiciona despesas.

## Recursos implementados

- 5 abas nativas bonitas
- Adicionar/editar/excluir transações com UX excelente
- Formulário de despesa com teclado numérico, picker de categoria fiel à planilha, métodos de pagamento (Pix, Cartão etc)
- Lista filtrável e pesquisável
- Gráficos Swift Charts (pizza de categorias + barras de gasto diário vs orçamento)
- Tela de Orçamento com toggles, soma automática, preview do diário
- Investimentos com totais e taxas de referência editáveis (USD/BRL, BTC/BRL, etc)
- Relatórios com export CSV
- Explicação "Como funciona" embutida
- Estados vazios lindos
- Haptics, confirmações, suporte Dynamic Type
- Totalmente em português brasileiro natural

## Próximos passos / extensões fáceis

- WidgetKit + App Intent para "Restante Hoje" na tela inicial
- Suporte a múltiplos meses com override de planejamento (armazenar snapshot mensal)
- Integração com CoinGecko para preço BTC automático (hoje manual como na planilha)
- Importar CSV da planilha
- iCloud sync via CloudKit (SwiftData fácil)
- Notificações diárias de "quanto sobrou hoje"

## Dicas de uso no primeiro dia

1. Abra **Orçamento** e ajuste sua Renda Mensal (MEI).
2. Revise as despesas recorrentes (use os valores da sua planilha ou os exemplos).
3. Defina quanto quer alocar para Metas todo mês.
4. Volte para **Início** — veja seu Orçamento Diário.
5. Toque no FAB + e registre seus gastos do dia.
6. Observe o "Restante Hoje" mudar com roll-over mágico.

## Licença / Notas

Licenciado sob a GNU AGPL-3.0 — veja LICENSE.

App pessoal de produção pronto. Código limpo, moderno (Swift 6 ready), bem comentado, fácil de manter.

Feito para você se sentir no controle como em uma boa planilha — só que nativo, rápido e lindo no iPhone.

Boa sorte com suas finanças! 🇧🇷

---

**Nome do app:** OrçaDiário (sugestão premium brasileira: curto, moderno, confiável. Alternativas consideradas: "Orça", "DiaOrçado", "GranaDiária", "OrçaZen").

## Este repositório

Este é o repositório privado do projeto **OrçaDiário**.

Contém todos os arquivos fonte Swift/SwiftUI/SwiftData.

### Como usar a partir deste repo

1. Clone o repositório:
   ```bash
   git clone https://github.com/seu-usuario/OrcaDiario.git
   cd OrcaDiario
   ```

2. Siga as instruções em "Como criar e rodar no Xcode" acima.

### Estrutura no GitHub

- `README.md` — esta documentação
- `OrcaDiario/` — todos os arquivos fonte do app (Models, Views, Services, etc)
- `.gitignore` — otimizado para projetos Xcode/Swift

