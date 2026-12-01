import AppIntents
import Foundation
import SwiftData

/// Native App Intent for parsing bank SMS / notification text via iOS Shortcuts automations.
struct ParseBankMessageIntent: AppIntent {
    static var title: LocalizedStringResource = "Log Bank Notification or SMS"
    static var description = IntentDescription(
        "Parses a bank SMS or notification using your custom rules and logs the expense or income in OpenExpense."
    )
    static var openAppWhenRun: Bool = false

    @Parameter(
        title: "Message",
        description: "The raw SMS or notification text from your bank."
    )
    var message: String

    @Parameter(
        title: "Card (Optional)",
        description: "Optional card name override."
    )
    var cardOverride: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Log bank message \(\.$message)") {
            \.$cardOverride
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        let context = Persistence.sharedContainer.mainContext
        Persistence.seedDefaultsIfNeeded(context: context)

        let rules = (try? context.fetch(FetchDescriptor<BankParseRule>())) ?? []
        guard let parsed = BankMessageParser.parse(message, rules: rules) else {
            return .result()
        }

        let matchedCard = parsed.matchedRule?.card ?? CategorizationEngine.matchCard(for: cardOverride, in: context)
        let homeCurrency = CurrencyFormatter.currentCurrencyCode
        let isForeign = parsed.detectedCurrency != nil && parsed.detectedCurrency?.uppercased() != homeCurrency.uppercased()
        let finalAmount: Double
        if let foreignCode = parsed.detectedCurrency, isForeign {
            finalAmount = ExchangeRateService.convert(parsed.amount, from: foreignCode, to: homeCurrency)
        } else {
            finalAmount = parsed.amount
        }

        if parsed.isIncome {
            let entry = IncomeEntry(
                amount: finalAmount,
                source: parsed.merchant,
                accountLabel: matchedCard?.name ?? (parsed.matchedRule?.name ?? "Bank"),
                date: .now,
                note: "Auto-parsed",
                originalAmount: isForeign ? parsed.amount : nil,
                originalCurrency: isForeign ? parsed.detectedCurrency : nil,
                card: matchedCard
            )
            context.insert(entry)
            try context.save()

            NotificationManager.sendBankNotification(
                title: "Logged Income \(CurrencyFormatter.format(finalAmount, showSign: true))",
                body: "\(parsed.merchant) • \(entry.displayAccountName)"
            )
        } else {
            let category = CategorizationEngine.matchCategory(
                for: parsed.merchant,
                override: parsed.matchedRule?.defaultCategoryName,
                card: matchedCard,
                in: context
            )
            let expense = Expense(
                amount: finalAmount,
                merchant: parsed.merchant,
                date: .now,
                note: "Auto-parsed",
                cardName: matchedCard?.name ?? cardOverride,
                isFromApplePay: false,
                isRecurring: false,
                originalAmount: isForeign ? parsed.amount : nil,
                originalCurrency: isForeign ? parsed.detectedCurrency : nil,
                category: category,
                card: matchedCard
            )
            context.insert(expense)
            try context.save()

            NotificationManager.sendApplePayLoggedNotification(
                merchant: parsed.merchant,
                amount: finalAmount,
                categoryName: category?.name ?? "Other",
                cardName: expense.displayCardName
            )
        }

        return .result()
    }
}
