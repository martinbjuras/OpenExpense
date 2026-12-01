import Foundation
import SwiftData

/// Represents a monthly recurring expense (e.g. Rent, Subscriptions, Utilities).
@Model
final class RecurringExpense {
    var id: UUID
    var title: String
    var amount: Double
    /// Optional ISO currency code (e.g. "USD", "EUR"). Nil or matching home currency means home currency.
    var currencyCode: String?
    var dayOfMonth: Int
    var note: String
    var isActive: Bool
    /// Format "yyyy-MM" of the most recent month already logged, preventing duplicate entries.
    var lastLoggedMonthKey: String
    var category: Category?
    var card: Card?

    init(
        id: UUID = UUID(),
        title: String,
        amount: Double,
        currencyCode: String? = nil,
        dayOfMonth: Int = 1,
        note: String = "",
        isActive: Bool = true,
        lastLoggedMonthKey: String = "",
        category: Category? = nil,
        card: Card? = nil
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.currencyCode = currencyCode
        self.dayOfMonth = min(max(dayOfMonth, 1), 31)
        self.note = note
        self.isActive = isActive
        self.lastLoggedMonthKey = lastLoggedMonthKey
        self.category = category
        self.card = card
    }

    /// Returns the approximate amount in the user's current home currency.
    func homeCurrencyAmount(homeCode: String = CurrencyFormatter.currentCurrencyCode) -> Double {
        guard let code = currencyCode, !code.isEmpty,
              code.uppercased() != homeCode.uppercased() else {
            return amount
        }
        return ExchangeRateService.convert(amount, from: code, to: homeCode)
    }

    func isForeignCurrency(homeCode: String = CurrencyFormatter.currentCurrencyCode) -> Bool {
        guard let code = currencyCode, !code.isEmpty else { return false }
        return code.uppercased() != homeCode.uppercased()
    }
}
