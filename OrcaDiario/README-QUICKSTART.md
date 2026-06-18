# OrçaDiário — Quickstart para Xcode

## Passos exatos para rodar

1. Abra Xcode.
2. **File → New → Project**
   - Template: **iOS → App**
   - Product Name: `OrçaDiário`
   - Team: sua conta Apple (ou None)
   - Organization Identifier: `br.com.seunome` (ex: br.com.pedromietto)
   - Interface: SwiftUI
   - Language: Swift
   - **Storage: SwiftData**
   - Minimum iOS: 18.0
3. Salve o projeto **dentro** da pasta `~/Developer/OrcaDiario` (ou arraste depois).
4. No navegador do projeto:
   - Delete os arquivos default gerados pelo Xcode (`ContentView.swift`, `Item.swift` se existirem).
5. Arraste **toda a pasta `OrcaDiario`** (ou adicione os arquivos um a um via "Add Files") para dentro do seu target.
6. Em **Build Settings**:
   - Swift Language Version: Swift 5 ou 6 (recomendado)
   - iOS Deployment Target: 18.0
7. Adicione o framework **Charts** (já vem com SwiftUI).
8. **Product → Run** (⌘R) no iPhone 16 simulator ou dispositivo.

Pronto. O app abre com dados de exemplo da planilha.

## O que você verá no primeiro launch

- Dashboard com "Restante hoje" (número gigante)
- Roll-over funcionando com as transações de exemplo
- Despesas preenchidas
- Orçamento com os valores da sua planilha
- Investimentos com holdings da planilha

## Dicas

- Mude a renda e despesas na aba "Orçamento" — tudo recalcula instantaneamente.
- Adicione despesas reais com o grande botão + 
- Experimente gastar menos ou mais em um dia e veja o "Restante hoje" atualizar com carry.

Divirta-se controlando seu dinheiro com estilo brasileiro premium.
