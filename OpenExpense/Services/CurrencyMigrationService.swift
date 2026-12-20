import Foundation
import SwiftData

/// Handles lossless conversion of existing local records when the user changes their default app currency.
@MainActor
enum CurrencyMigrationService {
    /// Converts all stored expenses, income entries, recurring bills, and the monthly budget
    /// from `oldCurrency` to `newCurrency`.
    ///
    /// - Entries that were native in `oldCurrency` preserve their exact original amount & `oldCurrency`
    ///   (so they behave like foreign-currency entries and round-trip losslessly if switched back).
    /// - Entries whose `originalCurrency` matches `newCurrency` are restored directly to their exact
    ///   `originalAmount` with `originalCurrency = nil`.
    /// - Entries in a third currency are reconverted from their preserved `originalAmount` / `originalCurrency`.
    /// - Recurring bills with `currencyCode == nil` are pinned to `oldCurrency` so their native amount stays intact.
    static func migrateAll(
        from oldCurrency: String,
        to newCurrency: String,
        in context: ModelContext,
        budgetAmount: inout Double
    ) {
        let oldCode = oldCurrency.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let newCode = newCurrency.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !oldCode.isEmpty, !newCode.isEmpty, oldCode != newCode else { return }

        // 1. Expenses
        let expenses = (try? context.fetch(FetchDescriptor<Expense>())) ?? []
        for expense in expenses {
            if let origAmount = expense.originalAmount,
               let origCurrency = expense.originalCurrency?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(),
               !origCurrency.isEmpty {
                if origCurrency == newCode {
                    expense.amount = origAmount
                    expense.originalAmount = nil
                    expense.originalCurrency = nil
                } else {
                    expense.amount = ExchangeRateService.convert(origAmount, from: origCurrency, to: newCode)
                }
            } else {
                expense.originalAmount = expense.amount
                expense.originalCurrency = oldCode
                expense.amount = ExchangeRateService.convert(expense.amount, from: oldCode, to: newCode)
            }
        }

        // 2. Income entries
        let incomeEntries = (try? context.fetch(FetchDescriptor<IncomeEntry>())) ?? []
        for entry in incomeEntries {
            if let origAmount = entry.originalAmount,
               let origCurrency = entry.originalCurrency?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(),
               !origCurrency.isEmpty {
                if origCurrency == newCode {
                    entry.amount = origAmount
                    entry.originalAmount = nil
                    entry.originalCurrency = nil
                } else {
                    entry.amount = ExchangeRateService.convert(origAmount, from: origCurrency, to: newCode)
                }
            } else {
                entry.originalAmount = entry.amount
                entry.originalCurrency = oldCode
                entry.amount = ExchangeRateService.convert(entry.amount, from: oldCode, to: newCode)
            }
        }

        // 3. Recurring bills (keep their native amount, pin their currency so they don't silently re-denominate)
        let recurringItems = (try? context.fetch(FetchDescriptor<RecurringExpense>())) ?? []
        for item in recurringItems {
            let existingCode = item.currencyCode?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() ?? ""
            if existingCode.isEmpty {
                item.currencyCode = oldCode
            } else if existingCode == newCode {
                item.currencyCode = nil
            }
        }

        // 4. Monthly budget target
        if budgetAmount > 0 {
            budgetAmount = ExchangeRateService.convert(budgetAmount, from: oldCode, to: newCode).rounded()
        }

        try? context.save()
    }
}
