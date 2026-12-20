import SwiftData
import SwiftUI

private func ordinal(_ number: Int) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .ordinal
    return formatter.string(from: NSNumber(value: number)) ?? "\(number)"
}

struct RecurringExpensesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \RecurringExpense.dayOfMonth) private var recurringItems: [RecurringExpense]
    @AppStorage(CurrencyFormatter.currencyKey) private var currencyCode = ""

    @State private var showAddSheet = false
    @State private var editingItem: RecurringExpense?

    private var homeCurrencyCode: String {
        currencyCode.isEmpty ? CurrencyFormatter.currentCurrencyCode : currencyCode
    }

    private var monthlyTotal: Double {
        recurringItems
            .filter(\.isActive)
            .reduce(0) { $0 + $1.homeCurrencyAmount(homeCode: homeCurrencyCode) }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                if !recurringItems.isEmpty {
                    MinimalCard(padding: 18, cornerRadius: 20) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("MONTHLY FIXED BILLS")
                                    .font(.system(size: 10, weight: .semibold))
                                    .tracking(1.1)
                                    .foregroundStyle(Theme.textSecondary)
                                Text(CurrencyFormatter.format(monthlyTotal, currencyCode: currencyCode))
                                    .font(.system(size: 28, weight: .bold, design: .rounded))
                                    .foregroundStyle(Theme.textPrimary)
                                    .contentTransition(.numericText())
                            }
                            Spacer()
                            Text("\(recurringItems.filter(\.isActive).count) active")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Theme.textTertiary)
                        }
                    }
                }

                Text("Active recurring payments are automatically logged to Spending on their scheduled day each month.")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textSecondary)

                if recurringItems.isEmpty {
                    MinimalEmptyState(
                        icon: "arrow.triangle.2.circlepath",
                        title: "No recurring bills yet",
                        subtitle: "Add rent, utilities, or subscriptions to have them logged automatically every month."
                    )
                } else {
                    MinimalCard(padding: 0, cornerRadius: 20) {
                        VStack(spacing: 0) {
                            ForEach(Array(recurringItems.enumerated()), id: \.element.id) { index, item in
                                HStack(spacing: 14) {
                                    CategoryBadge(
                                        icon: item.category?.icon ?? "arrow.triangle.2.circlepath",
                                        color: item.isActive ? (item.category?.color ?? .white) : Theme.textTertiary,
                                        size: 38
                                    )

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(item.title)
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(item.isActive ? Theme.textPrimary : Theme.textTertiary)
                                            .lineLimit(1)

                                        HStack(spacing: 6) {
                                            Text("Monthly • \(ordinal(item.dayOfMonth))")
                                                .font(.system(size: 12))
                                                .foregroundStyle(Theme.textSecondary)

                                            if let card = item.card {
                                                Text("• \(card.name)")
                                                    .font(.system(size: 12))
                                                    .foregroundStyle(Theme.textTertiary)
                                                    .lineLimit(1)
                                            }
                                        }
                                    }

                                    Spacer()

                                    VStack(alignment: .trailing, spacing: 2) {
                                        let isForeign = item.isForeignCurrency(homeCode: homeCurrencyCode)
                                        Text(CurrencyFormatter.format(item.homeCurrencyAmount(homeCode: homeCurrencyCode), currencyCode: homeCurrencyCode))
                                            .font(.system(size: 15, weight: .bold, design: .rounded))
                                            .foregroundStyle(item.isActive ? Theme.textPrimary : Theme.textTertiary)

                                        if isForeign, let code = item.currencyCode {
                                            Text(CurrencyFormatter.format(item.amount, currencyCode: code))
                                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                                .foregroundStyle(Theme.textTertiary)
                                        }

                                        if !item.isActive {
                                            Text("Paused")
                                                .font(.system(size: 10, weight: .semibold))
                                                .foregroundStyle(Theme.textTertiary)
                                        }
                                    }
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    Haptics.light()
                                    editingItem = item
                                }
                                .contextMenu {
                                    Button {
                                        logNow(item)
                                    } label: {
                                        Label("Log Now", systemImage: "plus.circle")
                                    }
                                    Button {
                                        item.isActive.toggle()
                                        try? modelContext.save()
                                    } label: {
                                        Label(item.isActive ? "Pause" : "Resume", systemImage: item.isActive ? "pause" : "play")
                                    }
                                    Button(role: .destructive) {
                                        deleteItem(item)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }

                                if index < recurringItems.count - 1 {
                                    Divider().background(Theme.borderSubtle).padding(.leading, 66)
                                }
                            }
                        }
                    }
                }
            }
            .padding(20)
            .padding(.bottom, 60)
        }
        .background(Theme.background)
        .navigationTitle("Recurring Bills")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showAddSheet = true
                } label: {
                    Image(systemName: "plus")
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.textPrimary)
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            RecurringEditorSheet(item: nil)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Theme.background)
        }
        .sheet(item: $editingItem) { item in
            RecurringEditorSheet(item: item)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Theme.background)
        }
    }

    private func logNow(_ item: RecurringExpense) {
        let isForeign = item.isForeignCurrency(homeCode: homeCurrencyCode)
        let convertedAmount = item.homeCurrencyAmount(homeCode: homeCurrencyCode)
        let expense = Expense(
            amount: convertedAmount,
            merchant: item.title,
            date: .now,
            note: item.note.isEmpty ? "Monthly recurring" : item.note,
            cardName: item.card?.name,
            isFromApplePay: false,
            isRecurring: true,
            originalAmount: isForeign ? item.amount : nil,
            originalCurrency: isForeign ? item.currencyCode : nil,
            category: item.category,
            card: item.card
        )
        modelContext.insert(expense)
        item.lastLoggedMonthKey = RecurringService.monthKey()
        try? modelContext.save()
        Haptics.success()
    }

    private func deleteItem(_ item: RecurringExpense) {
        Haptics.medium()
        withAnimation(Theme.springSnappy) {
            modelContext.delete(item)
            try? modelContext.save()
        }
    }
}

struct RecurringEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Category.sortOrder) private var categories: [Category]
    @Query(sort: \Card.sortOrder) private var cards: [Card]

    let item: RecurringExpense?

    @State private var title: String
    @State private var amountText: String
    @State private var entryCurrencyCode: String
    @State private var dayOfMonth: Int
    @State private var note: String
    @State private var isActive: Bool
    @State private var selectedCategory: Category?
    @State private var selectedCard: Card?

    init(item: RecurringExpense?) {
        self.item = item
        _title = State(initialValue: item?.title ?? "")
        _amountText = State(initialValue: item != nil ? String(format: "%.2f", item!.amount) : "")
        _entryCurrencyCode = State(initialValue: (item?.currencyCode?.isEmpty == false ? item!.currencyCode! : CurrencyFormatter.currentCurrencyCode))
        _dayOfMonth = State(initialValue: item?.dayOfMonth ?? 1)
        _note = State(initialValue: item?.note ?? "")
        _isActive = State(initialValue: item?.isActive ?? true)
        _selectedCategory = State(initialValue: item?.category)
        _selectedCard = State(initialValue: item?.card)
    }

    private var homeCurrencyCode: String {
        CurrencyFormatter.currentCurrencyCode
    }

    private var isForeignCurrency: Bool {
        entryCurrencyCode.uppercased() != homeCurrencyCode.uppercased()
    }

    private var parsedAmount: Double {
        CategorizationEngine.parseAmount(from: amountText) ?? 0
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && parsedAmount > 0
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    MinimalCard(padding: 16, cornerRadius: 18) {
                        VStack(spacing: 14) {
                            fieldRow(label: "Title") {
                                TextField("e.g. Rent, Internet, Gym", text: $title)
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Theme.textPrimary)
                            }

                            Divider().background(Theme.borderSubtle)

                            fieldRow(label: "Amount (\(CurrencyFormatter.symbol(for: entryCurrencyCode)))") {
                                TextField("0.00", text: $amountText)
                                    .keyboardType(.decimalPad)
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 17, weight: .bold, design: .rounded))
                                    .foregroundStyle(Theme.textPrimary)
                            }

                            if isForeignCurrency && parsedAmount > 0 {
                                HStack {
                                    Spacer()
                                    let approx = ExchangeRateService.convert(parsedAmount, from: entryCurrencyCode, to: homeCurrencyCode)
                                    Text("≈ \(CurrencyFormatter.format(approx, currencyCode: homeCurrencyCode))")
                                        .font(.system(size: 12, weight: .medium, design: .rounded))
                                        .foregroundStyle(Theme.textTertiary)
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
                            }

                            Divider().background(Theme.borderSubtle)

                            HStack {
                                Text("Billing Date")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Theme.textSecondary)
                                Spacer()
                                Picker("Billing Date", selection: $dayOfMonth) {
                                    ForEach(1...31, id: \.self) { day in
                                        Text(ordinal(day)).tag(day)
                                    }
                                }
                                .pickerStyle(.menu)
                                .labelsHidden()
                                .tint(Theme.textPrimary)
                            }

                            Divider().background(Theme.borderSubtle)

                            fieldRow(label: "Note") {
                                TextField("Optional", text: $note)
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 14))
                                    .foregroundStyle(Theme.textPrimary)
                            }

                            if item != nil {
                                Divider().background(Theme.borderSubtle)
                                Toggle("Active", isOn: $isActive)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Theme.textSecondary)
                                    .tint(Theme.accentPositive)
                            }
                        }
                    }

                    if !cards.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("CARD")
                                .font(.system(size: 11, weight: .semibold))
                                .tracking(1.1)
                                .foregroundStyle(Theme.textSecondary)
                                .padding(.leading, 4)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    pillButton(label: "None", dotColor: nil, isSelected: selectedCard == nil) {
                                        selectedCard = nil
                                    }
                                    ForEach(cards) { card in
                                        pillButton(label: card.name, dotColor: card.color, isSelected: selectedCard?.id == card.id) {
                                            selectedCard = card
                                        }
                                    }
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("CATEGORY")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(1.1)
                            .foregroundStyle(Theme.textSecondary)
                            .padding(.leading, 4)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(categories) { category in
                                    pillButton(
                                        label: category.name,
                                        dotColor: category.color,
                                        isSelected: selectedCategory?.id == category.id
                                    ) {
                                        selectedCategory = category
                                    }
                                }
                            }
                        }
                    }

                    if let item {
                        Button(role: .destructive) {
                            Haptics.medium()
                            modelContext.delete(item)
                            try? modelContext.save()
                            dismiss()
                        } label: {
                            Text("Delete Recurring Bill")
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
                }
                .padding(20)
            }
            .background(Theme.background)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(item == nil ? "New Recurring Bill" : "Edit Recurring Bill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.textPrimary)
                        .disabled(!canSave)
                }
            }
            .onAppear {
                if selectedCategory == nil {
                    selectedCategory = categories.first(where: { $0.name.caseInsensitiveCompare("Bills") == .orderedSame }) ?? categories.first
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

    private func pillButton(label: String, dotColor: Color?, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.selection()
            withAnimation(Theme.springSnappy) {
                action()
            }
        } label: {
            HStack(spacing: 6) {
                if let dotColor {
                    Circle()
                        .fill(isSelected ? Theme.buttonPrimaryFg : dotColor)
                        .frame(width: 7, height: 7)
                }
                Text(label)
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

    private func save() {
        guard let amount = CategorizationEngine.parseAmount(from: amountText), amount > 0 else { return }
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else { return }

        let storedCurrency: String? = isForeignCurrency ? entryCurrencyCode : nil

        if let item {
            item.title = cleanTitle
            item.amount = amount
            item.currencyCode = storedCurrency
            item.dayOfMonth = dayOfMonth
            item.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
            item.isActive = isActive
            item.category = selectedCategory
            item.card = selectedCard
        } else {
            let newItem = RecurringExpense(
                title: cleanTitle,
                amount: amount,
                currencyCode: storedCurrency,
                dayOfMonth: dayOfMonth,
                note: note.trimmingCharacters(in: .whitespacesAndNewlines),
                isActive: true,
                category: selectedCategory,
                card: selectedCard
            )
            modelContext.insert(newItem)
            try? modelContext.save()
            // Immediately log if due today or earlier this month
            RecurringService.processDueRecurringExpenses(in: modelContext)
        }

        try? modelContext.save()
        Haptics.success()
        dismiss()
    }
}
