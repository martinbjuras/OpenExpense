import SwiftData
import SwiftUI

struct ExpenseDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Category.sortOrder) private var categories: [Category]
    @Query(sort: \Card.sortOrder) private var cards: [Card]

    @Bindable var expense: Expense

    @State private var amountText: String
    @State private var entryCurrencyCode: String
    @State private var convertedAmountText: String
    @State private var isConvertedManuallyEdited = false
    @FocusState private var isConvertedFieldFocused: Bool
    @State private var merchant: String
    @State private var note: String
    @State private var date: Date
    @State private var selectedCategory: Category?
    @State private var selectedCard: Card?
    @State private var isRecurring: Bool
    @State private var rememberMerchantRule = true
    @State private var originalCategoryID: UUID?

    init(expense: Expense) {
        self.expense = expense
        let homeCode = CurrencyFormatter.currentCurrencyCode
        let initialCurrency: String
        let initialEntryAmount: Double
        if let origCurrency = expense.originalCurrency, !origCurrency.isEmpty,
           let origAmount = expense.originalAmount {
            initialCurrency = origCurrency.uppercased()
            initialEntryAmount = origAmount
        } else {
            initialCurrency = homeCode
            initialEntryAmount = expense.amount
        }
        _entryCurrencyCode = State(initialValue: initialCurrency)
        _amountText = State(initialValue: String(format: "%.2f", initialEntryAmount))
        _convertedAmountText = State(initialValue: String(format: "%.2f", expense.amount))
        _merchant = State(initialValue: expense.merchant)
        _note = State(initialValue: expense.note)
        _date = State(initialValue: expense.date)
        _selectedCategory = State(initialValue: expense.category)
        _selectedCard = State(initialValue: expense.card)
        _isRecurring = State(initialValue: expense.isRecurring)
        _originalCategoryID = State(initialValue: expense.category?.id)
    }

    private var homeCurrencyCode: String {
        CurrencyFormatter.currentCurrencyCode
    }

    private var isForeignCurrency: Bool {
        entryCurrencyCode.uppercased() != homeCurrencyCode.uppercased()
    }

    private var categoryChanged: Bool {
        selectedCategory?.id != originalCategoryID
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    if expense.isFromApplePay {
                        HStack(spacing: 8) {
                            Image(systemName: "wave.3.right")
                                .font(.system(size: 13, weight: .semibold))
                            Text("Logged automatically via Apple Pay")
                                .font(.system(size: 13, weight: .medium))
                            if let card = expense.cardName, !card.isEmpty {
                                Text("• \(card)")
                                    .foregroundStyle(Theme.textTertiary)
                            }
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
                                    .foregroundStyle(Theme.textPrimary)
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

                            fieldRow(label: "Merchant") {
                                TextField("Merchant", text: $merchant)
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(Theme.textPrimary)
                            }

                            Divider().background(Theme.borderSubtle)

                            fieldRow(label: "Note") {
                                TextField("Optional", text: $note)
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 15))
                                    .foregroundStyle(Theme.textPrimary)
                            }

                            Divider().background(Theme.borderSubtle)

                            DatePicker("Date", selection: $date, displayedComponents: [.date, .hourAndMinute])
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
        
                            Divider().background(Theme.borderSubtle)

                            Toggle("Recurring bill", isOn: $isRecurring)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                                .tint(Theme.accentPositive)
                        }
                    }

                    if !cards.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("CARD")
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
                                        Text("None")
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

                    VStack(alignment: .leading, spacing: 10) {
                        Text("CATEGORY")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(1.1)
                            .foregroundStyle(Theme.textSecondary)
                            .padding(.leading, 4)

                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 105), spacing: 8)], spacing: 8) {
                            ForEach(categories) { category in
                                let isSelected = selectedCategory?.id == category.id
                                Button {
                                    Haptics.selection()
                                    withAnimation(Theme.springSnappy) {
                                        selectedCategory = category
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: category.icon)
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(isSelected ? Theme.buttonPrimaryFg : category.color)
                                        Text(category.name)
                                            .font(.system(size: 13, weight: .semibold))
                                            .lineLimit(1)
                                    }
                                    .foregroundStyle(isSelected ? Theme.buttonPrimaryFg : Theme.textPrimary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .padding(.horizontal, 10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(isSelected ? Theme.buttonPrimaryBg : Theme.surface)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .strokeBorder(isSelected ? Color.clear : Theme.border, lineWidth: 0.75)
                                            )
                                    )
                                }
                                .buttonStyle(PressableButtonStyle())
                            }
                        }
                    }

                    if categoryChanged && !merchant.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                       let catName = selectedCategory?.name {
                        MinimalCard(padding: 14, cornerRadius: 16) {
                            Toggle(isOn: $rememberMerchantRule) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Remember for Apple Pay")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text("Always categorize \"\(merchant)\" as \(catName)")
                                        .font(.system(size: 12))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                            }
                            .tint(Theme.accentPositive)
                        }
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    Button(role: .destructive) {
                        Haptics.medium()
                        modelContext.delete(expense)
                        try? modelContext.save()
                        dismiss()
                    } label: {
                        Text("Delete Transaction")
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
            .navigationTitle("Transaction")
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
                expense.originalAmount = parsed
                expense.originalCurrency = entryCurrencyCode.uppercased()
                if let customConverted = CategorizationEngine.parseAmount(from: convertedAmountText), customConverted > 0 {
                    expense.amount = customConverted
                } else {
                    expense.amount = ExchangeRateService.convert(parsed, from: entryCurrencyCode, to: homeCurrencyCode)
                }
            } else {
                expense.amount = parsed
                expense.originalAmount = nil
                expense.originalCurrency = nil
            }
        }
        let cleanMerchant = merchant.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanMerchant.isEmpty {
            expense.merchant = cleanMerchant
        }
        expense.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        expense.date = date
        expense.category = selectedCategory
        expense.card = selectedCard
        expense.isRecurring = isRecurring
        if let selectedCard {
            expense.cardName = selectedCard.name
        }

        if categoryChanged && rememberMerchantRule && !cleanMerchant.isEmpty,
           let catName = selectedCategory?.name {
            CategorizationEngine.learnRule(merchant: cleanMerchant, categoryName: catName, in: modelContext)
        }

        try? modelContext.save()
        Haptics.success()
        dismiss()
    }
}
