import AppIntents
import Foundation
import SwiftData

/// Native App Intent triggered automatically by iOS Shortcuts' "Transaction" Automation when tapping Apple Pay.
struct LogApplePayIntent: AppIntent {
    static var title: LocalizedStringResource = "Log Card Transaction"
    static var description = IntentDescription(
        "Automatically logs and categorizes a card purchase in OpenExpense."
    )
    static var openAppWhenRun: Bool = false

    @Parameter(
        title: "Amount",
        description: "Transaction amount (e.g. $12.50 or 12.50)."
    )
    var amountText: String

    @Parameter(
        title: "Merchant",
        description: "Merchant name for the purchase."
    )
    var merchant: String

    @Parameter(
        title: "Card",
        description: "Optional card or pass name used for the tap."
    )
    var card: String?

    @Parameter(
        title: "Category (Optional)",
        description: "Leave empty to let OpenExpense auto-categorize based on the merchant."
    )
    var categoryOverride: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Log \(\.$amountText) at \(\.$merchant)") {
            \.$card
            \.$categoryOverride
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        guard let rawAmount = CategorizationEngine.parseAmount(from: amountText), rawAmount > 0 else {
            NotificationManager.sendApplePayFailedNotification(merchant: merchant)
            return .result()
        }

        let homeCurrency = CurrencyFormatter.currentCurrencyCode
        let detectedCurrency = ExchangeRateService.detectCurrencyCode(from: amountText, homeCurrency: homeCurrency)
        let isForeign = detectedCurrency != nil && detectedCurrency?.uppercased() != homeCurrency.uppercased()
        let finalAmount: Double
        if let foreignCode = detectedCurrency, isForeign {
            finalAmount = ExchangeRateService.convert(rawAmount, from: foreignCode, to: homeCurrency)
        } else {
            finalAmount = rawAmount
        }

        let cleanMerchant = merchant.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayMerchant = cleanMerchant.isEmpty ? "Apple Pay Purchase" : cleanMerchant
        let cleanCard = card?.trimmingCharacters(in: .whitespacesAndNewlines)

        // Remember discovered Apple Pay card names so users can import or link them in Settings
        ApplePayCardStore.record(cleanCard)

        let context = Persistence.sharedContainer.mainContext
        Persistence.seedDefaultsIfNeeded(context: context)

        let matchedCard = CategorizationEngine.matchCard(for: cleanCard, in: context)

        let category = CategorizationEngine.matchCategory(
            for: displayMerchant,
            override: categoryOverride,
            card: matchedCard,
            in: context
        )

        let expense = Expense(
            amount: finalAmount,
            merchant: displayMerchant,
            date: .now,
            note: "",
            cardName: cleanCard,
            isFromApplePay: true,
            isRecurring: false,
            originalAmount: isForeign ? rawAmount : nil,
            originalCurrency: isForeign ? detectedCurrency : nil,
            category: category,
            card: matchedCard
        )

        context.insert(expense)
        try context.save()

        let categoryLabel = category?.name ?? "Other"
        NotificationManager.sendApplePayLoggedNotification(
            merchant: displayMerchant,
            amount: finalAmount,
            categoryName: categoryLabel,
            cardName: expense.displayCardName
        )

        return .result()
    }
}
