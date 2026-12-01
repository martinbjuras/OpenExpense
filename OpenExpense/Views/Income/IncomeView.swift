import SwiftData
import SwiftUI

struct IncomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \IncomeEntry.date, order: .reverse) private var allIncome: [IncomeEntry]
    @Query(sort: \Card.sortOrder) private var cards: [Card]

    @AppStorage(CurrencyFormatter.currencyKey) private var currencyCode = ""

    @Binding var selectedMonth: Date
    @State private var selectedCardID: UUID?
    @State private var editingEntry: IncomeEntry?

    private var monthIncome: [IncomeEntry] {
        let cal = Calendar.current
        return allIncome.filter { cal.isDate($0.date, equalTo: selectedMonth, toGranularity: .month) }
    }

    private var filteredIncome: [IncomeEntry] {
        guard let selectedCardID else { return monthIncome }
        return monthIncome.filter { $0.card?.id == selectedCardID }
    }

    private var filteredTotal: Double {
        filteredIncome.reduce(0) { $0 + $1.amount }
    }

    private var ytdTotalIncome: Double {
        let cal = Calendar.current
        return allIncome
            .filter { cal.isDate($0.date, equalTo: selectedMonth, toGranularity: .year) }
            .reduce(0) { $0 + $1.amount }
    }

    /// Only show cards that have at least one income entry (this month or ever) or all cards when income exists.
    private var cardsWithIncome: [Card] {
        let ids = Set(allIncome.compactMap { $0.card?.id })
        return cards.filter { ids.contains($0.id) }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                header
                heroCard
                if !cardsWithIncome.isEmpty {
                    cardFilterRow
                }
                incomeListSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 110)
        }
        .background(Theme.background)
        .sheet(item: $editingEntry) { entry in
            IncomeDetailSheet(entry: entry)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Theme.background)
        }
    }

    private var header: some View {
        HStack {
            Text("Income")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
            Spacer()
            MonthSwitcher(selectedMonth: $selectedMonth)
        }
    }

    private var heroCard: some View {
        MinimalCard(padding: 20, cornerRadius: 24) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(selectedCardID == nil ? "RECEIVED THIS MONTH" : "CARD INCOME")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1.2)
                        .foregroundStyle(Theme.textSecondary)

                    Spacer()

                    Text("\(filteredIncome.count) \(filteredIncome.count == 1 ? "payment" : "payments")")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                }

                Text(CurrencyFormatter.format(filteredTotal, currencyCode: currencyCode))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.accentPositive)
                    .contentTransition(.numericText())
                    .animation(Theme.springSmooth, value: filteredTotal)

                Text("Year to date: \(CurrencyFormatter.format(ytdTotalIncome, currencyCode: currencyCode))")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }

    private var cardFilterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterPill(title: "All", color: Theme.textPrimary, isSelected: selectedCardID == nil) {
                    selectedCardID = nil
                }

                ForEach(cardsWithIncome) { card in
                    let isSelected = selectedCardID == card.id
                    filterPill(title: card.name, color: card.color, isSelected: isSelected) {
                        selectedCardID = isSelected ? nil : card.id
                    }
                }
            }
            .padding(.horizontal, 1)
        }
    }

    private func filterPill(title: String, color: Color, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.selection()
            withAnimation(Theme.springSnappy) {
                action()
            }
        } label: {
            HStack(spacing: 6) {
                Circle()
                    .fill(isSelected ? Theme.buttonPrimaryFg : color)
                    .frame(width: 7, height: 7)
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(isSelected ? Theme.buttonPrimaryFg : Theme.textPrimary)
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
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
    private var incomeListSection: some View {
        if filteredIncome.isEmpty {
            MinimalEmptyState(
                icon: "banknote",
                title: "No payments logged",
                subtitle: "Log paychecks, freelance work, or transfers — optionally linked to a card or bank account."
            )
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Text("PAYMENTS")
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(0.6)
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, 4)

                MinimalCard(padding: 0, cornerRadius: 20) {
                    VStack(spacing: 0) {
                        ForEach(Array(filteredIncome.enumerated()), id: \.element.id) { index, entry in
                            HStack(spacing: 14) {
                                CategoryBadge(
                                    icon: "arrow.down.left",
                                    color: Theme.accentPositive,
                                    size: 40
                                )

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(entry.source)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(Theme.textPrimary)
                                        .lineLimit(1)

                                    HStack(spacing: 6) {
                                        if let card = entry.card {
                                            HStack(spacing: 4) {
                                                Circle()
                                                    .fill(card.color)
                                                    .frame(width: 6, height: 6)
                                                Text(card.name)
                                                    .font(.system(size: 12, weight: .medium))
                                                    .foregroundStyle(Theme.textSecondary)
                                            }
                                        } else {
                                            Text(entry.displayAccountName)
                                                .font(.system(size: 12, weight: .medium))
                                                .foregroundStyle(Theme.textSecondary)
                                        }
                                        Text("• \(shortDate(entry.date))")
                                            .font(.system(size: 12))
                                            .foregroundStyle(Theme.textTertiary)
                                    }
                                }

                                Spacer()

                                VStack(alignment: .trailing, spacing: 2) {
                                    Text(CurrencyFormatter.format(entry.amount, currencyCode: currencyCode, showSign: true))
                                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                                        .foregroundStyle(Theme.accentPositive)

                                    if let origAmount = entry.originalAmount,
                                       let origCurrency = entry.originalCurrency {
                                        Text(CurrencyFormatter.format(origAmount, currencyCode: origCurrency))
                                            .font(.system(size: 11, weight: .medium, design: .rounded))
                                            .foregroundStyle(Theme.textTertiary)
                                    }
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                Haptics.light()
                                editingEntry = entry
                            }
                            .contextMenu {
                                Button {
                                    editingEntry = entry
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                Button(role: .destructive) {
                                    deleteIncome(entry)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }

                            if index < filteredIncome.count - 1 {
                                Divider()
                                    .background(Theme.borderSubtle)
                                    .padding(.leading, 68)
                            }
                        }
                    }
                }
            }
            .animation(Theme.springSmooth, value: filteredIncome.count)
        }
    }

    private func deleteIncome(_ entry: IncomeEntry) {
        Haptics.medium()
        withAnimation(Theme.springSnappy) {
            modelContext.delete(entry)
            try? modelContext.save()
        }
    }

    private func shortDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: date)
    }
}
