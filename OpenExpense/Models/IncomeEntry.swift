import Foundation
import SwiftData

/// Represents work payments and other income.
/// Optionally linked to a `Card` if deposited into a tracked card/bank account, or left standalone.
@Model
final class IncomeEntry {
    var id: UUID
    var amount: Double
    var source: String
    var accountLabel: String
    var date: Date
    var note: String
    /// Original foreign amount & ISO currency code when logged in a non-home currency.
    var originalAmount: Double?
    var originalCurrency: String?
    var card: Card?

    init(
        id: UUID = UUID(),
        amount: Double,
        source: String,
        accountLabel: String = "",
        date: Date = .now,
        note: String = "",
        originalAmount: Double? = nil,
        originalCurrency: String? = nil,
        card: Card? = nil
    ) {
        self.id = id
        self.amount = amount
        self.source = source
        self.accountLabel = accountLabel
        self.date = date
        self.note = note
        self.originalAmount = originalAmount
        self.originalCurrency = originalCurrency
        self.card = card
    }

    var displayAccountName: String {
        if let cardName = card?.name, !cardName.isEmpty {
            return cardName
        }
        let cleaned = accountLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "Other Account" : cleaned
    }
}
