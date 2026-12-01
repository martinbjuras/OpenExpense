import Foundation
import SwiftData

/// User-configurable rule for parsing bank SMS / notification text via Shortcuts.
@Model
final class BankParseRule {
    var id: UUID
    var name: String
    /// Case-insensitive keyword that must appear in the SMS/notification (e.g. bank name or "spent").
    var triggerKeyword: String
    /// Optional regex with capture group 1 for the amount. Leave empty to use smart auto-detection.
    var amountRegex: String
    /// Optional regex with capture group 1 for the merchant/source. Leave empty to use smart auto-detection.
    var merchantRegex: String
    /// Whether matched messages should be logged as Income instead of Expense.
    var isIncome: Bool
    var card: Card?
    var defaultCategoryName: String

    init(
        id: UUID = UUID(),
        name: String,
        triggerKeyword: String,
        amountRegex: String = "",
        merchantRegex: String = "",
        isIncome: Bool = false,
        card: Card? = nil,
        defaultCategoryName: String = ""
    ) {
        self.id = id
        self.name = name
        self.triggerKeyword = triggerKeyword
        self.amountRegex = amountRegex
        self.merchantRegex = merchantRegex
        self.isIncome = isIncome
        self.card = card
        self.defaultCategoryName = defaultCategoryName
    }
}
