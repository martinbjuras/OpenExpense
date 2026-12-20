import SwiftData
import SwiftUI

struct IncomeDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Card.sortOrder) private var cards: [Card]

    @Bindable var entry: IncomeEntry

    @State private var amountText: String
    @State private var entryCurrencyCode: String
    @State private var convertedAmountText: String
    @State private var isConvertedManuallyEdited = false
    @FocusState private var isConvertedFieldFocused: Bool
    @State private var source: String
    @State private var accountLabel: String
    @State private var note: String
    @State private var date: Date
    @State private var selectedCard: Card?

    init(entry: IncomeEntry) {
        self.entry = entry
        let homeCode = CurrencyFormatter.currentCurrencyCode
        let initialCurrency: String
        let initialEntryAmount: Double
        if let origCurrency = entry.originalCurrency, !origCurrency.isEmpty,
           let origAmount = entry.originalAmount {
            initialCurrency = origCurrency.uppercased()
            initialEntryAmount = origAmount
        } else {
            initialCurrency = homeCode
            initialEntryAmount = entry.amount
        }
        _entryCurrencyCode = State(initialValue: initialCurrency)
        _amountText = State(initialValue: String(format: "%.2f", initialEntryAmount))
        _convertedAmountText = State(initialValue: String(format: "%.2f", entry.amount))
        _source = State(initialValue: entry.source)
        _accountLabel = State(initialValue: entry.accountLabel)
        _note = State(initialValue: entry.note)
        _date = State(initialValue: entry.date)
        _selectedCard = State(initialValue: entry.card)
    }

    private var homeCurrencyCode: String {
        CurrencyFormatter.currentCurrencyCode
    }

    private var isForeignCurrency: Bool {
        entryCurrencyCode.uppercased() != homeCurrencyCode.uppercased()
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    if isForeignCurrency {
                        HStack(spacing: 8) {
                            Image(systemName: "globe")
                                .font(.system(size: 13, weight: .semibold))
                            Text("Converted to \(homeCurrencyCode) automatically • edit converted amount below if bank FX differed")
                                .font(.system(size: 12, weight: .medium))
                        }
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Theme.border, lineWidth: 0.75)
                        )
                    }

                    MinimalCard(padding: 16, cornerRadius: 18) {
                        VStack(spacing: 14) {
                            fieldRow(label: "Amount (\(CurrencyFormatter.symbol(for: entryCurrencyCode)))") {
                                TextField("0.00", text: $amountText)
                                    .keyboardType(.decimalPad)
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 18, weight: .bold, design: .rounded))
                                    .foregroundStyle(Theme.accentPositive)
                                    .onChange(of: amountText) { _, newValue in
                                        if isForeignCurrency && !isConvertedManuallyEdited,
                                           let parsed = CategorizationEngine.parseAmount(from: newValue), parsed > 0 {
                                            let converted = ExchangeRateService.convert(parsed, from: entryCurrencyCode, to: homeCurrencyCode)
                                            convertedAmountText = String(format: "%.2f", converted)
                                        }
                                    }
                            }

                            Divider().background(Theme.borderSubtle)

                            HStack {
                                Text("Currency")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Theme.textSecondary)
                                Spacer()
                                Picker("Currency", selection: $entryCurrencyCode) {
                                    ForEach(CurrencyFormatter.pickerCurrencies(including: entryCurrencyCode), id: \.code) { currency in
                                        Text(currency.name).tag(currency.code)
                                    }
                                }
                                .pickerStyle(.menu)
                                .labelsHidden()
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .tint(Theme.textPrimary)
                                .onChange(of: entryCurrencyCode) { _, newCode in
                                    isConvertedManuallyEdited = false
                                    if newCode.uppercased() != homeCurrencyCode.uppercased(),
                                       let parsed = CategorizationEngine.parseAmount(from: amountText), parsed > 0 {
                                        let converted = ExchangeRateService.convert(parsed, from: newCode, to: homeCurrencyCode)
                                        convertedAmountText = String(format: "%.2f", converted)
                                    }
                                }
                            }

                            if isForeignCurrency {
                                Divider().background(Theme.borderSubtle)

                                fieldRow(label: "In \(homeCurrencyCode) (\(CurrencyFormatter.symbol(for: homeCurrencyCode)))") {
                                    TextField("0.00", text: $convertedAmountText)
                                        .keyboardType(.decimalPad)
                                        .multilineTextAlignment(.trailing)
                                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                                        .foregroundStyle(Theme.textSecondary)
                                        .focused($isConvertedFieldFocused)
                                        .onChange(of: convertedAmountText) { _, _ in
                                            if isConvertedFieldFocused {
                                                isConvertedManuallyEdited = true
                                            }
                                        }
                                }
                            }

                            Divider().background(Theme.borderSubtle)

                            fieldRow(label: "Source") {
                                TextField("e.g. Monthly Salary", text: $source)
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(Theme.textPrimary)
                            }

                            if selectedCard == nil {
                                Divider().background(Theme.borderSubtle)

                                fieldRow(label: "Account") {
                                    TextField("Optional (e.g. Checking)", text: $accountLabel)
                                        .multilineTextAlignment(.trailing)
                                        .font(.system(size: 15))
                                        .foregroundStyle(Theme.textPrimary)
                                }
                            }

                            Divider().background(Theme.borderSubtle)

                            fieldRow(label: "Note") {
                                TextField("Optional", text: $note)
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 15))
                                    .foregroundStyle(Theme.textPrimary)
                            }

                            Divider().background(Theme.borderSubtle)

                            DatePicker("Date", selection: $date, displayedComponents: [.date])
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                                }
                    }

                    if !cards.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("CARD / ACCOUNT")
                                .font(.system(size: 11, weight: .semibold))
                                .tracking(1.1)
                                .foregroundStyle(Theme.textSecondary)
                                .padding(.leading, 4)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    Button {
                                        Haptics.selection()
                                        withAnimation(Theme.springSnappy) {
                                            selectedCard = nil
                                        }
                                    } label: {
                                        Text("Other Account")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(selectedCard == nil ? Theme.buttonPrimaryFg : Theme.textPrimary)
                                            .padding(.horizontal, 13)
                                            .padding(.vertical, 9)
                                            .background(
                                                Capsule()
                                                    .fill(selectedCard == nil ? Theme.buttonPrimaryBg : Theme.surface)
                                                    .overlay(
                                                        Capsule()
                                                            .strokeBorder(selectedCard == nil ? Color.clear : Theme.border, lineWidth: 0.75)
                                                    )
                                            )
                                    }
                                    .buttonStyle(PressableButtonStyle())

                                    ForEach(cards) { card in
                                        let isSelected = selectedCard?.id == card.id
                                        Button {
                                            Haptics.selection()
                                            withAnimation(Theme.springSnappy) {
                                                selectedCard = card
                                            }
                                        } label: {
                                            HStack(spacing: 6) {
                                                Circle()
                                                    .fill(isSelected ? Theme.buttonPrimaryFg : card.color)
                                                    .frame(width: 7, height: 7)
                                                Text(card.name)
                                                    .font(.system(size: 13, weight: .semibold))
                                            }
                                            .foregroundStyle(isSelected ? Theme.buttonPrimaryFg : Theme.textPrimary)
                                            .padding(.horizontal, 13)
                                            .padding(.vertical, 9)
                                            .background(
                                                Capsule()
                                                    .fill(isSelected ? Theme.buttonPrimaryBg : Theme.surface)
                                                    .overlay(
                                                        Capsule()
                                                            .strokeBorder(isSelected ? Color.clear : Theme.border, lineWidth: 0.75)
                                                    )
                                            )
                                        }
                                        .buttonStyle(PressableButtonStyle())
                                    }
                                }
                            }
                        }
                    }

                    Button(role: .destructive) {
                        Haptics.medium()
                        modelContext.delete(entry)
                        try? modelContext.save()
                        dismiss()
                    } label: {
                        Text("Delete Payment")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.accentDanger)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(Theme.border, lineWidth: 0.75)
                            )
                    }
                    .buttonStyle(PressableButtonStyle())
                }
                .padding(20)
            }
            .background(Theme.background)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Income Payment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveChanges() }
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.textPrimary)
                }
            }
        }
    }

    private func fieldRow<Content: View>(label: String, @ViewBuilder content: () -> Content) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
            Spacer()
            content()
        }
    }

    private func saveChanges() {
        if let parsed = CategorizationEngine.parseAmount(from: amountText), parsed > 0 {
            if isForeignCurrency {
                entry.originalAmount = parsed
                entry.originalCurrency = entryCurrencyCode.uppercased()
                if let customConverted = CategorizationEngine.parseAmount(from: convertedAmountText), customConverted > 0 {
                    entry.amount = customConverted
                } else {
                    entry.amount = ExchangeRateService.convert(parsed, from: entryCurrencyCode, to: homeCurrencyCode)
                }
            } else {
                entry.amount = parsed
                entry.originalAmount = nil
                entry.originalCurrency = nil
            }
        }
        let cleanSource = source.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanSource.isEmpty {
            entry.source = cleanSource
        }
        entry.card = selectedCard
        entry.accountLabel = selectedCard?.name ?? accountLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.date = date

        try? modelContext.save()
        Haptics.success()
        dismiss()
    }
}
