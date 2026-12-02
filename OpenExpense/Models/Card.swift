import Foundation
import SwiftData
import SwiftUI

/// Represents a payment card or account (e.g., Main Card, Bills, Groceries) to classify spending and optional income.
@Model
final class Card {
    var id: UUID
    var name: String
    var subtitle: String
    var applePayMatch: String
    var defaultCategoryName: String
    var colorHex: String
    var sortOrder: Int

    @Relationship(deleteRule: .nullify, inverse: \Expense.card)
    var expenses: [Expense] = []

    @Relationship(deleteRule: .nullify, inverse: \IncomeEntry.card)
    var incomeEntries: [IncomeEntry] = []

    init(
        id: UUID = UUID(),
        name: String,
        subtitle: String = "",
        applePayMatch: String = "",
        defaultCategoryName: String = "",
        colorHex: String = "FFFFFF",
        sortOrder: Int = 0
    ) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.applePayMatch = applePayMatch
        self.defaultCategoryName = defaultCategoryName
        self.colorHex = colorHex
        self.sortOrder = sortOrder
    }

    var color: Color {
        Color(hex: colorHex)
    }

    /// The keyword used to match incoming Apple Pay Shortcuts card names.
    var effectiveMatchKeyword: String {
        let custom = applePayMatch.trimmingCharacters(in: .whitespacesAndNewlines)
        return (custom.isEmpty ? name : custom).lowercased()
    }
}
