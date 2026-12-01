import Foundation
import SwiftData

@Model
final class Expense {
    var id: UUID
    var amount: Double
    var merchant: String
    var date: Date
    var note: String
    var cardName: String?
    var isFromApplePay: Bool = false
    var isRecurring: Bool = false
    /// Original foreign amount & ISO currency code when logged in a non-home currency.
    var originalAmount: Double?
    var originalCurrency: String?
    var category: Category?
    var card: Card?

    init(
        id: UUID = UUID(),
        amount: Double,
        merchant: String,
        date: Date = .now,
        note: String = "",
        cardName: String? = nil,
        isFromApplePay: Bool = false,
        isRecurring: Bool = false,
        originalAmount: Double? = nil,
        originalCurrency: String? = nil,
        category: Category? = nil,
        card: Card? = nil
    ) {
        self.id = id
        self.amount = amount
        self.merchant = merchant
        self.date = date
        self.note = note
        self.cardName = cardName
        self.isFromApplePay = isFromApplePay
        self.isRecurring = isRecurring
        self.originalAmount = originalAmount
        self.originalCurrency = originalCurrency
        self.category = category
        self.card = card
    }

    /// Display name for the card (prefers linked `Card`, falls back to raw `cardName` from Apple Pay).
    var displayCardName: String? {
        if let name = card?.name, !name.isEmpty {
            return name
        }
        if let raw = cardName?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty {
            return raw
        }
        return nil
    }
}
