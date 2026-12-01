import Foundation
import SwiftData

@MainActor
enum RecurringService {
    static func monthKey(for date: Date = .now) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM"
        return formatter.string(from: date)
    }

    /// Marks any older expenses created before `isRecurring` existed if they match a recurring bill.
    static func backfillRecurringFlags(in context: ModelContext) {
        let recurring = (try? context.fetch(FetchDescriptor<RecurringExpense>())) ?? []
        let expenses = (try? context.fetch(FetchDescriptor<Expense>(predicate: #Predicate { !$0.isRecurring }))) ?? []
        guard !expenses.isEmpty else { return }

        var changed = false
        for expense in expenses {
            let matchesNote = expense.note.caseInsensitiveCompare("Monthly recurring") == .orderedSame
            let matchesRule = recurring.contains { rule in
                rule.title.caseInsensitiveCompare(expense.merchant) == .orderedSame &&
                abs(rule.amount - expense.amount) < 0.01
            }
            if matchesNote || matchesRule {
                expense.isRecurring = true
                changed = true
            }
        }
        if changed {
            try? context.save()
        }
    }

    /// Checks all active recurring expenses and logs any that are due for the current month.
    @discardableResult
    static func processDueRecurringExpenses(in context: ModelContext, now: Date = .now) -> Int {
        backfillRecurringFlags(in: context)
        let descriptor = FetchDescriptor<RecurringExpense>(predicate: #Predicate { $0.isActive })
        guard let items = try? context.fetch(descriptor), !items.isEmpty else { return 0 }

        let cal = Calendar.current
        let currentKey = monthKey(for: now)
        let currentDay = cal.component(.day, from: now)
        let daysInMonth = cal.range(of: .day, in: .month, for: now)?.count ?? 28

        var loggedCount = 0
        for item in items {
            guard item.lastLoggedMonthKey != currentKey else { continue }
            let targetDay = min(item.dayOfMonth, daysInMonth)
            guard currentDay >= targetDay else { continue }

            var components = cal.dateComponents([.year, .month], from: now)
            components.day = targetDay
            components.hour = 9
            components.minute = 0
            let dueDate = cal.date(from: components) ?? now

            let homeCurrency = CurrencyFormatter.currentCurrencyCode
            let isForeign = item.isForeignCurrency(homeCode: homeCurrency)
            let convertedAmount = item.homeCurrencyAmount(homeCode: homeCurrency)

            let expense = Expense(
                amount: convertedAmount,
                merchant: item.title,
                date: dueDate,
                note: item.note.isEmpty ? "Monthly recurring" : item.note,
                cardName: item.card?.name,
                isFromApplePay: false,
                isRecurring: true,
                originalAmount: isForeign ? item.amount : nil,
                originalCurrency: isForeign ? item.currencyCode : nil,
                category: item.category,
                card: item.card
            )
            context.insert(expense)
            item.lastLoggedMonthKey = currentKey
            loggedCount += 1
        }

        if loggedCount > 0 {
            try? context.save()
        }
        return loggedCount
    }
}
