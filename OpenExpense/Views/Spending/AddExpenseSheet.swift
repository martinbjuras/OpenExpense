import SwiftData
import SwiftUI

struct AddExpenseSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Category.sortOrder) private var categories: [Category]
    @Query(sort: \Card.sortOrder) private var cards: [Card]

    @State private var amountText = ""
    @State private var entryCurrencyCode: String = CurrencyFormatter.currentCurrencyCode
    @State private var merchant = ""
    @State private var note = ""
    @State private var date: Date = .now
    @State private var selectedCategory: Category?
    @State private var selectedCard: Card?
    @State private var didManuallySelectCategory = false
    @State private var showDatePicker = false
    @State private var repeatMonthly = false

    private var parsedAmount: Double {
        Double(amountText) ?? 0
    }

    private var homeCurrencyCode: String {
        CurrencyFormatter.currentCurrencyCode
    }

    private var isForeignCurrency: Bool {
        entryCurrencyCode.uppercased() != homeCurrencyCode.uppercased()
    }

    private var convertedAmount: Double {
        guard isForeignCurrency else { return parsedAmount }
        return ExchangeRateService.convert(parsedAmount, from: entryCurrencyCode, to: homeCurrencyCode)
    }

    private var displayAmount: String {
        let symbol = CurrencyFormatter.symbol(for: entryCurrencyCode)
        if amountText.isEmpty {
            return "\(symbol)0"
        }
        return "\(symbol)\(amountText)"
    }

    private var canSave: Bool {
        parsedAmount > 0
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
                .padding(.horizontal, 20)
                .padding(.top, 16)

            Spacer(minLength: 8)

            // Hero amount display
            VStack(spacing: 4) {
                Text(displayAmount)
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .foregroundStyle(amountText.isEmpty ? Theme.textTertiary : Theme.textPrimary)
                    .contentTransition(.numericText())
                    .animation(Theme.springSnappy, value: amountText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)

                if isForeignCurrency && parsedAmount > 0 {
                    Text("≈ \(CurrencyFormatter.format(convertedAmount, currencyCode: homeCurrencyCode))")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.textSecondary)
                        .contentTransition(.numericText())
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, 24)

            Spacer(minLength: 12)

            // Merchant & note inputs
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    Image(systemName: "storefront")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.textTertiary)
                    TextField("Merchant or title (e.g. Starbucks)", text: $merchant)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Theme.textPrimary)
                        .submitLabel(.done)
                        .onChange(of: merchant) { _, newValue in
                            guard !didManuallySelectCategory else { return }
                            if let matched = CategorizationEngine.matchCategory(for: newValue, card: selectedCard, in: modelContext) {
                                withAnimation(Theme.springSnappy) {
                                    selectedCategory = matched
                                }
                            }
                        }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Theme.border, lineWidth: 0.75)
                )

                HStack(spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "note.text")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.textTertiary)
                        TextField("Note (optional)", text: $note)
                            .font(.system(size: 14))
                            .foregroundStyle(Theme.textPrimary)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Theme.border, lineWidth: 0.75)
                    )

                    Button {
                        Haptics.selection()
                        withAnimation(Theme.springSnappy) {
                            repeatMonthly.toggle()
                        }
                    } label: {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(repeatMonthly ? Theme.buttonPrimaryFg : Theme.textSecondary)
                            .frame(width: 38, height: 38)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(repeatMonthly ? Theme.buttonPrimaryBg : Theme.surface)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(repeatMonthly ? Color.clear : Theme.border, lineWidth: 0.75)
                                    )
                            )
                    }
                    .buttonStyle(PressableButtonStyle())
                    .accessibilityLabel("Repeat monthly")

                    Button {
                        Haptics.light()
                        withAnimation(Theme.springSnappy) {
                            showDatePicker.toggle()
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "calendar")
                                .font(.system(size: 13))
                            Text(shortDate)
                                .font(.system(size: 13, weight: .medium))
                        }
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Theme.border, lineWidth: 0.75)
                        )
                    }
                    .buttonStyle(PressableButtonStyle())
                }

                if showDatePicker {
                    DatePicker("Date", selection: $date, displayedComponents: [.date, .hourAndMinute])
                        .datePickerStyle(.compact)
                        .labelsHidden()
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
            }
            .padding(.horizontal, 20)

            // Optional Card picker strip (shown when user has added cards)
            if !cards.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(cards) { card in
                            let isSelected = selectedCard?.id == card.id
                            Button {
                                Haptics.selection()
                                withAnimation(Theme.springSnappy) {
                                    selectedCard = isSelected ? nil : card
                                    if !didManuallySelectCategory,
                                       let nextCard = selectedCard,
                                       merchant.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                                       !nextCard.defaultCategoryName.isEmpty,
                                       let defaultCat = categories.first(where: { $0.name.caseInsensitiveCompare(nextCard.defaultCategoryName) == .orderedSame }) {
                                        selectedCategory = defaultCat
                                    }
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(isSelected ? Theme.buttonPrimaryFg : card.color)
                                        .frame(width: 7, height: 7)
                                    Text(card.name)
                                        .font(.system(size: 12, weight: .semibold))
                                }
                                .foregroundStyle(isSelected ? Theme.buttonPrimaryFg : Theme.textPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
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
                    .padding(.horizontal, 20)
                }
                .padding(.top, 12)
            }

            // Category picker strip
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(categories) { category in
                        let isSelected = selectedCategory?.id == category.id
                        Button {
                            Haptics.selection()
                            didManuallySelectCategory = true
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
                            }
                            .foregroundStyle(isSelected ? Theme.buttonPrimaryFg : Theme.textPrimary)
                            .padding(.horizontal, 12)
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
                .padding(.horizontal, 20)
            }
            .padding(.vertical, 16)

            // Fast numpad
            MinimalNumpad(amountText: $amountText)
                .padding(.horizontal, 20)

            // Save CTA
            Button {
                saveExpense()
            } label: {
                Text(repeatMonthly ? "Add Monthly Expense" : "Add Expense")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(canSave ? Theme.buttonPrimaryFg : Theme.textTertiary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(canSave ? Theme.buttonPrimaryBg : Theme.surfaceElevated)
                    )
            }
            .buttonStyle(PressableButtonStyle())
            .disabled(!canSave)
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 16)
        }
        .background(Theme.background)
        .dismissKeyboardOnSwipe()
        .onAppear {
            if selectedCategory == nil {
                selectedCategory = categories.first
            }
        }
    }

    private var topBar: some View {
        HStack {
            Text("New Expense")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)
            Spacer()

            Menu {
                ForEach(CurrencyFormatter.pickerCurrencies(including: entryCurrencyCode), id: \.code) { item in
                    Button {
                        Haptics.selection()
                        withAnimation(Theme.springSnappy) {
                            entryCurrencyCode = item.code
                        }
                    } label: {
                        HStack {
                            Text(item.name)
                            if entryCurrencyCode == item.code {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(entryCurrencyCode)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .bold))
                }
                .foregroundStyle(isForeignCurrency ? Theme.buttonPrimaryFg : Theme.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(isForeignCurrency ? Theme.buttonPrimaryBg : Theme.surfaceElevated, in: Capsule())
            }

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 30, height: 30)
                    .background(Theme.surfaceElevated, in: Circle())
            }
            .buttonStyle(PressableButtonStyle())
        }
    }

    private var shortDate: String {
        if Calendar.current.isDateInToday(date) { return "Today" }
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: date)
    }

    private func saveExpense() {
        guard parsedAmount > 0 else { return }
        let cleanMerchant = merchant.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalCategory = selectedCategory ?? categories.first
        let title = cleanMerchant.isEmpty ? (finalCategory?.name ?? "Expense") : cleanMerchant

        let finalAmount = convertedAmount
        let expense = Expense(
            amount: finalAmount,
            merchant: title,
            date: date,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            cardName: selectedCard?.name,
            isFromApplePay: false,
            isRecurring: repeatMonthly,
            originalAmount: isForeignCurrency ? parsedAmount : nil,
            originalCurrency: isForeignCurrency ? entryCurrencyCode : nil,
            category: finalCategory,
            card: selectedCard
        )
        modelContext.insert(expense)

        if repeatMonthly {
            let day = Calendar.current.component(.day, from: date)
            let recurring = RecurringExpense(
                title: title,
                amount: isForeignCurrency ? parsedAmount : finalAmount,
                currencyCode: isForeignCurrency ? entryCurrencyCode : nil,
                dayOfMonth: day,
                note: note.trimmingCharacters(in: .whitespacesAndNewlines),
                isActive: true,
                lastLoggedMonthKey: RecurringService.monthKey(for: date),
                category: finalCategory,
                card: selectedCard
            )
            modelContext.insert(recurring)
        }

        // If user entered a specific merchant name and chose a category, remember it for Apple Pay!
        if !cleanMerchant.isEmpty, let catName = finalCategory?.name, didManuallySelectCategory {
            CategorizationEngine.learnRule(merchant: cleanMerchant, categoryName: catName, in: modelContext)
        }

        try? modelContext.save()
        Haptics.success()
        dismiss()
    }
}
