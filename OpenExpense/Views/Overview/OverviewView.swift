import SwiftData
import SwiftUI

struct OverviewView: View {
    @Query(sort: \Expense.date, order: .reverse) private var allExpenses: [Expense]
    @Query(sort: \IncomeEntry.date, order: .reverse) private var allIncome: [IncomeEntry]
    @Query(sort: \Card.sortOrder) private var cards: [Card]
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    @AppStorage("monthlyBudgetEnabled") private var budgetEnabled = false
    @AppStorage("monthlyBudgetAmount") private var budgetAmount: Double = 1500
    @AppStorage(CurrencyFormatter.currencyKey) private var currencyCode = ""
    @AppStorage("overviewCardsExpanded") private var cardsExpanded = true
    @AppStorage("excludeRecurringFromMonthly") private var excludeRecurring = false

    @Binding var selectedMonth: Date
    let onSelectCardFilter: (CardFilter) -> Void
    let onSelectCategory: (UUID) -> Void

    @State private var showAddCard = false

    private var monthExpenses: [Expense] {
        let cal = Calendar.current
        return allExpenses.filter { cal.isDate($0.date, equalTo: selectedMonth, toGranularity: .month) }
    }

    private var hasRecurringInMonth: Bool {
        monthExpenses.contains(where: \.isRecurring)
    }

    private var monthIncome: [IncomeEntry] {
        let cal = Calendar.current
        return allIncome.filter { cal.isDate($0.date, equalTo: selectedMonth, toGranularity: .month) }
    }

    private var totalSpent: Double {
        monthExpenses.reduce(0) { $0 + $1.amount }
    }

    /// Spending counted toward the monthly budget (excludes recurring bills when toggle is ON).
    private var budgetSpent: Double {
        let items = excludeRecurring ? monthExpenses.filter { !$0.isRecurring } : monthExpenses
        return items.reduce(0) { $0 + $1.amount }
    }

    private var totalIncome: Double {
        monthIncome.reduce(0) { $0 + $1.amount }
    }

    private var netTotal: Double {
        totalIncome - totalSpent
    }

    private var unassignedExpenses: [Expense] {
        monthExpenses.filter { $0.card == nil }
    }

    private var unassignedTotal: Double {
        unassignedExpenses.reduce(0) { $0 + $1.amount }
    }

    private var categoryBreakdown: [(category: Category, total: Double, count: Int)] {
        let grouped = Dictionary(grouping: monthExpenses) { $0.category?.id }
        return categories.compactMap { cat in
            guard let items = grouped[cat.id], !items.isEmpty else { return nil }
            return (cat, items.reduce(0) { $0 + $1.amount }, items.count)
        }
        .sorted { $0.total > $1.total }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                header
                heroNetCard
                cardsSection
                categoriesSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 110)
        }
        .background(Theme.background)
        .sheet(isPresented: $showAddCard) {
            CardEditorSheet(card: nil)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Theme.background)
        }
    }

    private var header: some View {
        HStack {
            Text("Overview")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
            Spacer()
            MonthSwitcher(selectedMonth: $selectedMonth)
        }
    }

    private var heroNetCard: some View {
        let netColor: Color = {
            if netTotal > 0 { return Theme.accentPositive }
            if netTotal < 0 { return Theme.accentDanger }
            return Theme.textPrimary
        }()

        return MinimalCard(padding: 20, cornerRadius: 24) {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("NET BALANCE")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1.2)
                        .foregroundStyle(Theme.textSecondary)

                    Text(CurrencyFormatter.format(netTotal, currencyCode: currencyCode, showSign: netTotal != 0))
                        .font(.system(size: 38, weight: .bold, design: .rounded))
                        .foregroundStyle(netColor)
                        .contentTransition(.numericText())
                        .animation(Theme.springSmooth, value: netTotal)
                }

                Divider().background(Theme.borderSubtle)

                // Symmetric Income vs. Spending breakdown
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.down.left")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(Theme.accentPositive)
                            Text("INCOME")
                                .font(.system(size: 10, weight: .semibold))
                                .tracking(0.9)
                                .foregroundStyle(Theme.textSecondary)
                        }

                        Text(CurrencyFormatter.format(totalIncome, currencyCode: currencyCode))
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.accentPositive)
                            .contentTransition(.numericText())
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        Text("\(monthIncome.count) \(monthIncome.count == 1 ? "payment" : "payments")")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.textTertiary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Divider()
                        .frame(height: 44)
                        .background(Theme.borderSubtle)

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(Theme.accentDanger)
                            Text("SPENDING")
                                .font(.system(size: 10, weight: .semibold))
                                .tracking(0.9)
                                .foregroundStyle(Theme.textSecondary)
                        }

                        Text(CurrencyFormatter.format(totalSpent, currencyCode: currencyCode))
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.accentDanger)
                            .contentTransition(.numericText())
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        Text("\(monthExpenses.count) \(monthExpenses.count == 1 ? "expense" : "expenses")")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.textTertiary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if budgetEnabled && budgetAmount > 0 {
                    let ratio = min(budgetSpent / budgetAmount, 1.0)
                    let barColor: Color = budgetSpent > budgetAmount
                        ? Theme.accentDanger
                        : (ratio > 0.8 ? Theme.accentWarning : Theme.textPrimary)

                    Divider().background(Theme.borderSubtle)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("MONTHLY BUDGET")
                                .font(.system(size: 10, weight: .semibold))
                                .tracking(0.9)
                                .foregroundStyle(Theme.textSecondary)

                            Spacer()

                            if hasRecurringInMonth || excludeRecurring {
                                Button {
                                    Haptics.selection()
                                    withAnimation(Theme.springSnappy) {
                                        excludeRecurring.toggle()
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "arrow.triangle.2.circlepath")
                                            .font(.system(size: 10, weight: .semibold))
                                        Text(excludeRecurring ? "Excl. recurring" : "Incl. recurring")
                                            .font(.system(size: 11, weight: .semibold))
                                    }
                                    .foregroundStyle(excludeRecurring ? Theme.accentWarning : Theme.textTertiary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Theme.surfaceElevated, in: Capsule())
                                }
                                .buttonStyle(PressableButtonStyle())
                            }
                        }

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Theme.surfaceElevated)
                                    .frame(height: 5)
                                Capsule()
                                    .fill(barColor)
                                    .frame(width: max(5, geo.size.width * ratio), height: 5)
                                    .animation(Theme.springSmooth, value: ratio)
                            }
                        }
                        .frame(height: 5)

                        HStack {
                            Text("\(CurrencyFormatter.format(budgetSpent, currencyCode: currencyCode)) of \(CurrencyFormatter.format(budgetAmount, currencyCode: currencyCode))")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Spacer()
                            Text("\(Int((budgetSpent / budgetAmount) * 100))%")
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(barColor)
                        }
                    }
                }
            }
        }
    }

    private var cardsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Button {
                    Haptics.selection()
                    withAnimation(Theme.springSnappy) {
                        cardsExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text("SPEND BY CARD")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(1.1)
                            .foregroundStyle(Theme.textSecondary)

                        if !cards.isEmpty {
                            Text("(\(cards.count))")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Theme.textTertiary)
                            Image(systemName: "chevron.down")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(Theme.textTertiary)
                                .rotationEffect(.degrees(cardsExpanded ? 0 : -90))
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    Haptics.light()
                    showAddCard = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 10, weight: .bold))
                        Text("Add")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Theme.surfaceElevated, in: Capsule())
                }
                .buttonStyle(PressableButtonStyle())
            }
            .padding(.horizontal, 2)

            if cards.isEmpty {
                MinimalCard(padding: 14, cornerRadius: 18) {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Classify spending by card")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text("Track each card & auto-match Apple Pay.")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer()
                        Button {
                            Haptics.light()
                            showAddCard = true
                        } label: {
                            Text("Add Card")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Theme.buttonPrimaryFg)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Theme.buttonPrimaryBg, in: Capsule())
                        }
                        .buttonStyle(PressableButtonStyle())
                    }
                }
            } else if cardsExpanded {
                MinimalCard(padding: 0, cornerRadius: 18) {
                    VStack(spacing: 0) {
                        ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                            let cardItems = monthExpenses.filter { $0.card?.id == card.id }
                            let cardSpend = cardItems.reduce(0) { $0 + $1.amount }
                            let cardIncome = monthIncome
                                .filter { $0.card?.id == card.id }
                                .reduce(0) { $0 + $1.amount }

                            Button {
                                onSelectCardFilter(.card(card.id))
                            } label: {
                                HStack(spacing: 10) {
                                    Circle()
                                        .fill(card.color)
                                        .frame(width: 8, height: 8)

                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(card.name)
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(Theme.textPrimary)
                                            .lineLimit(1)
                                        if !card.subtitle.isEmpty {
                                            Text(card.subtitle)
                                                .font(.system(size: 11))
                                                .foregroundStyle(Theme.textTertiary)
                                                .lineLimit(1)
                                        }
                                    }

                                    Spacer(minLength: 8)

                                    HStack(spacing: 8) {
                                        if cardIncome > 0 {
                                            Text(CurrencyFormatter.format(cardIncome, currencyCode: currencyCode, showSign: true))
                                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                                .foregroundStyle(Theme.accentPositive)
                                        }

                                        Text(CurrencyFormatter.format(cardSpend, currencyCode: currencyCode))
                                            .font(.system(size: 14, weight: .bold, design: .rounded))
                                            .foregroundStyle(cardSpend > 0 ? Theme.textPrimary : Theme.textTertiary)
                                            .contentTransition(.numericText())

                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(Theme.textTertiary)
                                    }
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 11)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            if index < cards.count - 1 || unassignedTotal > 0 {
                                Divider()
                                    .background(Theme.borderSubtle)
                                    .padding(.leading, 32)
                            }
                        }

                        if unassignedTotal > 0 {
                            Button {
                                onSelectCardFilter(.unassigned)
                            } label: {
                                HStack(spacing: 10) {
                                    Circle()
                                        .fill(Theme.textTertiary)
                                        .frame(width: 8, height: 8)
                                    Text("Unassigned")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(Theme.textSecondary)
                                    Spacer()
                                    HStack(spacing: 8) {
                                        Text(CurrencyFormatter.format(unassignedTotal, currencyCode: currencyCode))
                                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                                            .foregroundStyle(Theme.textSecondary)
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(Theme.textTertiary)
                                    }
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("SPEND BY CATEGORY")
                .font(.system(size: 11, weight: .semibold))
                .tracking(1.1)
                .foregroundStyle(Theme.textSecondary)
                .padding(.horizontal, 2)

            if categoryBreakdown.isEmpty {
                MinimalCard(padding: 20, cornerRadius: 20) {
                    Text("No spending recorded for this month yet.")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            } else {
                MinimalCard(padding: 0, cornerRadius: 20) {
                    VStack(spacing: 0) {
                        ForEach(Array(categoryBreakdown.enumerated()), id: \.element.category.id) { index, entry in
                            let share = totalSpent > 0 ? entry.total / totalSpent : 0
                            Button {
                                onSelectCategory(entry.category.id)
                            } label: {
                                VStack(spacing: 9) {
                                    HStack(spacing: 12) {
                                        CategoryBadge(icon: entry.category.icon, color: entry.category.color, size: 32)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(entry.category.name)
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundStyle(Theme.textPrimary)
                                            Text("\(entry.count) \(entry.count == 1 ? "item" : "items") • \(Int(round(share * 100)))%")
                                                .font(.system(size: 11))
                                                .foregroundStyle(Theme.textTertiary)
                                        }
                                        Spacer()
                                        Text(CurrencyFormatter.format(entry.total, currencyCode: currencyCode))
                                            .font(.system(size: 14, weight: .bold, design: .rounded))
                                            .foregroundStyle(Theme.textPrimary)
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(Theme.textTertiary)
                                    }

                                    GeometryReader { geo in
                                        ZStack(alignment: .leading) {
                                            Capsule()
                                                .fill(Theme.surfaceElevated)
                                                .frame(height: 4)
                                            Capsule()
                                                .fill(entry.category.color)
                                                .frame(width: max(6, geo.size.width * share), height: 4)
                                                .animation(Theme.springSmooth, value: share)
                                        }
                                    }
                                    .frame(height: 4)
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 13)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            if index < categoryBreakdown.count - 1 {
                                Divider()
                                    .background(Theme.borderSubtle)
                                    .padding(.leading, 60)
                            }
                        }
                    }
                }
            }
        }
    }
}
