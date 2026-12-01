import SwiftData
import SwiftUI

struct SpendingView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Expense.date, order: .reverse) private var allExpenses: [Expense]
    @Query(sort: \Category.sortOrder) private var categories: [Category]
    @Query(sort: \Card.sortOrder) private var cards: [Card]

    @AppStorage("monthlyBudgetEnabled") private var budgetEnabled = false
    @AppStorage("monthlyBudgetAmount") private var budgetAmount: Double = 1500
    @AppStorage(CurrencyFormatter.currencyKey) private var currencyCode = ""
    @AppStorage("excludeRecurringFromMonthly") private var excludeRecurring = false

    @Binding var selectedMonth: Date
    @Binding var selectedCategoryID: UUID?
    @Binding var cardFilter: CardFilter
    @State private var editingExpense: Expense?

    private var monthExpenses: [Expense] {
        let cal = Calendar.current
        return allExpenses.filter { cal.isDate($0.date, equalTo: selectedMonth, toGranularity: .month) }
    }

    private var budgetSpent: Double {
        let items = excludeRecurring ? monthExpenses.filter { !$0.isRecurring } : monthExpenses
        return items.reduce(0) { $0 + $1.amount }
    }

    private var hasUnassignedExpenses: Bool {
        monthExpenses.contains { $0.card == nil }
    }

    private var filteredExpenses: [Expense] {
        monthExpenses.filter { expense in
            let matchesCategory = selectedCategoryID == nil || expense.category?.id == selectedCategoryID
            let matchesCard: Bool = {
                switch cardFilter {
                case .all: return true
                case .card(let id): return expense.card?.id == id
                case .unassigned: return expense.card == nil
                }
            }()
            return matchesCategory && matchesCard
        }
    }

    private var totalSpent: Double {
        monthExpenses.reduce(0) { $0 + $1.amount }
    }

    private var filteredTotal: Double {
        let items = excludeRecurring ? filteredExpenses.filter { !$0.isRecurring } : filteredExpenses
        return items.reduce(0) { $0 + $1.amount }
    }

    private var categoryTotals: [(category: Category, total: Double)] {
        let grouped = Dictionary(grouping: monthExpenses) { $0.category?.id }
        return categories.compactMap { cat in
            guard let items = grouped[cat.id], !items.isEmpty else { return nil }
            return (cat, items.reduce(0) { $0 + $1.amount })
        }
        .sorted { $0.total > $1.total }
    }

    private var groupedByDay: [(day: Date, items: [Expense])] {
        let cal = Calendar.current
        let dict = Dictionary(grouping: filteredExpenses) { cal.startOfDay(for: $0.date) }
        return dict.keys.sorted(by: >).map { day in
            (day, (dict[day] ?? []).sorted { $0.date > $1.date })
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                header
                heroCard
                if !cards.isEmpty || cardFilter == .unassigned {
                    cardFilterRow
                }
                if !categoryTotals.isEmpty {
                    categoryFilterRow
                }
                transactionsSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 110)
        }
        .background(Theme.background)
        .sheet(item: $editingExpense) { expense in
            ExpenseDetailSheet(expense: expense)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Theme.background)
        }
    }

    private var header: some View {
        HStack {
            Text("Spending")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
            Spacer()
            MonthSwitcher(selectedMonth: $selectedMonth)
        }
    }

    private var heroCard: some View {
        MinimalCard(padding: 20, cornerRadius: 24) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    Text((selectedCategoryID == nil && cardFilter == .all ? "TOTAL SPENT" : "FILTERED SPEND") + (excludeRecurring ? " • EXCL. RECURRING" : ""))
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1.2)
                        .foregroundStyle(Theme.textSecondary)

                    Spacer()

                    Text("\(filteredExpenses.count) \(filteredExpenses.count == 1 ? "item" : "items")")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                }

                Text(CurrencyFormatter.format(filteredTotal, currencyCode: currencyCode))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                    .contentTransition(.numericText())
                    .animation(Theme.springSmooth, value: filteredTotal)

                if budgetEnabled && budgetAmount > 0 && selectedCategoryID == nil && cardFilter == .all {
                    budgetProgressBar
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
    }

    private var budgetProgressBar: some View {
        let ratio = min(budgetSpent / budgetAmount, 1.0)
        let remaining = budgetAmount - budgetSpent
        let barColor: Color = {
            if budgetSpent > budgetAmount { return Theme.accentDanger }
            if ratio > 0.8 { return Theme.accentWarning }
            return Theme.textPrimary
        }()

        return VStack(alignment: .leading, spacing: 8) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Theme.surfaceElevated)
                        .frame(height: 6)

                    Capsule()
                        .fill(barColor)
                        .frame(width: max(6, geo.size.width * ratio), height: 6)
                        .animation(Theme.springSmooth, value: ratio)
                }
            }
            .frame(height: 6)

            HStack {
                if remaining >= 0 {
                    Text("\(CurrencyFormatter.format(remaining, currencyCode: currencyCode)) left of \(CurrencyFormatter.format(budgetAmount, currencyCode: currencyCode))\(excludeRecurring ? " • excl. recurring" : "")")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    Text("Over budget by \(CurrencyFormatter.format(abs(remaining), currencyCode: currencyCode))\(excludeRecurring ? " • excl. recurring" : "")")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.accentDanger)
                }
                Spacer()
                Text("\(Int((budgetSpent / budgetAmount) * 100))%")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(barColor)
            }
        }
        .padding(.top, 2)
    }

    private var cardFilterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(
                    title: "All Cards",
                    icon: "creditcard",
                    color: Theme.textPrimary,
                    subtitle: nil,
                    isSelected: cardFilter == .all
                ) {
                    Haptics.selection()
                    withAnimation(Theme.springSnappy) {
                        cardFilter = .all
                    }
                }

                ForEach(cards) { card in
                    let isSelected = cardFilter == .card(card.id)
                    let cardSum = monthExpenses
                        .filter { $0.card?.id == card.id }
                        .reduce(0) { $0 + $1.amount }
                    filterChip(
                        title: card.name,
                        icon: "circle.fill",
                        color: card.color,
                        subtitle: cardSum > 0 ? CurrencyFormatter.format(cardSum, currencyCode: currencyCode) : nil,
                        isSelected: isSelected
                    ) {
                        Haptics.selection()
                        withAnimation(Theme.springSnappy) {
                            cardFilter = isSelected ? .all : .card(card.id)
                        }
                    }
                }

                if hasUnassignedExpenses || cardFilter == .unassigned {
                    let isSelected = cardFilter == .unassigned
                    let unassignedSum = monthExpenses
                        .filter { $0.card == nil }
                        .reduce(0) { $0 + $1.amount }
                    filterChip(
                        title: "Unassigned",
                        icon: "circle.dashed",
                        color: Theme.textSecondary,
                        subtitle: unassignedSum > 0 ? CurrencyFormatter.format(unassignedSum, currencyCode: currencyCode) : nil,
                        isSelected: isSelected
                    ) {
                        Haptics.selection()
                        withAnimation(Theme.springSnappy) {
                            cardFilter = isSelected ? .all : .unassigned
                        }
                    }
                }
            }
            .padding(.horizontal, 1)
        }
    }

    private var categoryFilterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(
                    title: "All",
                    icon: nil,
                    color: Theme.textPrimary,
                    subtitle: nil,
                    isSelected: selectedCategoryID == nil
                ) {
                    Haptics.selection()
                    withAnimation(Theme.springSnappy) {
                        selectedCategoryID = nil
                    }
                }

                ForEach(categoryTotals, id: \.category.id) { entry in
                    let isSelected = selectedCategoryID == entry.category.id
                    filterChip(
                        title: entry.category.name,
                        icon: entry.category.icon,
                        color: entry.category.color,
                        subtitle: CurrencyFormatter.format(entry.total, currencyCode: currencyCode),
                        isSelected: isSelected
                    ) {
                        Haptics.selection()
                        withAnimation(Theme.springSnappy) {
                            selectedCategoryID = isSelected ? nil : entry.category.id
                        }
                    }
                }
            }
            .padding(.horizontal, 1)
        }
    }

    private func filterChip(
        title: String,
        icon: String?,
        color: Color,
        subtitle: String?,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(isSelected ? Theme.buttonPrimaryFg : color)
                }
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .opacity(isSelected ? 0.7 : 0.55)
                }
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

    @ViewBuilder
    private var transactionsSection: some View {
        if groupedByDay.isEmpty {
            MinimalEmptyState(
                icon: "creditcard",
                title: "No transactions yet",
                subtitle: "Tap + below to add one, or connect Apple Pay in Settings for automatic logging."
            )
        } else {
            LazyVStack(alignment: .leading, spacing: 20) {
                ForEach(groupedByDay, id: \.day) { group in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(dayHeading(for: group.day))
                                .font(.system(size: 12, weight: .semibold))
                                .tracking(0.6)
                                .foregroundStyle(Theme.textSecondary)
                            Spacer()
                            let daySum = group.items.reduce(0) { $0 + $1.amount }
                            Text(CurrencyFormatter.format(daySum, currencyCode: currencyCode))
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(Theme.textTertiary)
                        }
                        .padding(.horizontal, 4)

                        MinimalCard(padding: 0, cornerRadius: 20) {
                            VStack(spacing: 0) {
                                ForEach(Array(group.items.enumerated()), id: \.element.id) { index, expense in
                                    ExpenseRow(expense: expense, currencyCode: currencyCode)
                                        .contentShape(Rectangle())
                                        .onTapGesture {
                                            Haptics.light()
                                            editingExpense = expense
                                        }
                                        .contextMenu {
                                            Button {
                                                editingExpense = expense
                                            } label: {
                                                Label("Edit", systemImage: "pencil")
                                            }
                                            Button(role: .destructive) {
                                                deleteExpense(expense)
                                            } label: {
                                                Label("Delete", systemImage: "trash")
                                            }
                                        }

                                    if index < group.items.count - 1 {
                                        Divider()
                                            .background(Theme.borderSubtle)
                                            .padding(.leading, 68)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .animation(Theme.springSmooth, value: filteredExpenses.count)
        }
    }

    private func deleteExpense(_ expense: Expense) {
        Haptics.medium()
        withAnimation(Theme.springSnappy) {
            modelContext.delete(expense)
            try? modelContext.save()
        }
    }

    private func dayHeading(for date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "TODAY" }
        if cal.isDateInYesterday(date) { return "YESTERDAY" }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE, MMM d"
        return formatter.string(from: date).uppercased()
    }
}

private struct ExpenseRow: View {
    let expense: Expense
    let currencyCode: String

    var body: some View {
        HStack(spacing: 14) {
            CategoryBadge(
                icon: expense.category?.icon ?? "ellipsis.circle.fill",
                color: expense.category?.color ?? Theme.textSecondary,
                size: 40
            )

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(expense.merchant)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)

                    if expense.isFromApplePay {
                        Image(systemName: "wave.3.right")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Theme.textSecondary)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Theme.surfaceElevated, in: Capsule())
                    }
                }

                HStack(spacing: 6) {
                    Text(expense.category?.name ?? "Other")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)

                    if let card = expense.displayCardName {
                        HStack(spacing: 4) {
                            if let cardColor = expense.card?.color {
                                Circle()
                                    .fill(cardColor)
                                    .frame(width: 6, height: 6)
                            }
                            Text(card)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Theme.textTertiary)
                                .lineLimit(1)
                        }
                    } else if !expense.note.isEmpty {
                        Text("• \(expense.note)")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.textTertiary)
                            .lineLimit(1)
                    }
                }
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text(CurrencyFormatter.format(expense.amount, currencyCode: currencyCode))
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)

                if let origAmount = expense.originalAmount,
                   let origCurrency = expense.originalCurrency {
                    Text(CurrencyFormatter.format(origAmount, currencyCode: origCurrency))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.textTertiary)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }
}
