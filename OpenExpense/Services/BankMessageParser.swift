import Foundation
import SwiftData

struct ParsedBankMessage {
    let amount: Double
    let detectedCurrency: String?
    let merchant: String
    let isIncome: Bool
    let matchedRule: BankParseRule?
}

@MainActor
enum BankMessageParser {
    /// Parses a raw bank SMS or notification message using user-configured rules first,
    /// then falling back to a universal smart parser.
    static func parse(_ message: String, rules: [BankParseRule]) -> ParsedBankMessage? {
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let lowered = trimmed.lowercased()
        let matchedRule = rules.first { rule in
            let key = rule.triggerKeyword.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            return !key.isEmpty && lowered.contains(key)
        }

        // 1. Extract amount
        var amount: Double?
        if let rule = matchedRule, !rule.amountRegex.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            if let captured = firstCapture(pattern: rule.amountRegex, in: trimmed) {
                amount = CategorizationEngine.parseAmount(from: captured)
            }
        }
        if amount == nil {
            amount = extractSmartAmount(from: trimmed)
        }
        guard let finalAmount = amount, finalAmount > 0 else { return nil }

        // 2. Extract merchant
        var merchant: String?
        if let rule = matchedRule, !rule.merchantRegex.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            merchant = firstCapture(pattern: rule.merchantRegex, in: trimmed)
        }
        if merchant == nil || merchant?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true {
            merchant = extractSmartMerchant(from: trimmed)
        }

        let cleanMerchant = (merchant?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 }
            ?? (matchedRule?.name ?? "Bank Transaction")

        // 3. Determine income vs expense
        let isIncome: Bool
        if let matchedRule {
            isIncome = matchedRule.isIncome
        } else {
            let incomeHints = ["received", "credited", "deposit", "salary", "payroll", "refunded"]
            isIncome = incomeHints.contains(where: { lowered.contains($0) })
        }

        let detectedCurrency = ExchangeRateService.detectCurrencyCode(from: trimmed)

        return ParsedBankMessage(
            amount: finalAmount,
            detectedCurrency: detectedCurrency,
            merchant: cleanMerchant,
            isIncome: isIncome,
            matchedRule: matchedRule
        )
    }

    static func firstCapture(pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: range) else { return nil }
        let groupIndex = match.numberOfRanges > 1 ? 1 : 0
        guard let swiftRange = Range(match.range(at: groupIndex), in: text) else { return nil }
        return String(text[swiftRange])
    }

    private static func extractSmartAmount(from text: String) -> Double? {
        // 1. Check known currency symbols (including EGP formats like E£, L.E., ج.م)
        let symbolPatterns = [
            #"(?:E£|£E|L\.?E\.?|ج\.م|ر\.ق|د\.إ|ر\.س|د\.ك|د\.ب|ر\.ع|د\.أ|د\.م|QR|KD|BD|JD|RM|Rp\.?|Rs\.?|KSh|[$€£¥₹₩₺฿₪₱₫₦₴৳₾₡₵])\s*([0-9][0-9,\.]*)"#,
            #"([0-9][0-9,\.]*)\s*(?:E£|£E|L\.?E\.?|ج\.م|ر\.ق|د\.إ|ر\.س|kr|zł|Kč|Ft|lei)\b"#
        ]
        for pattern in symbolPatterns {
            if let raw = firstCapture(pattern: pattern, in: text),
               let parsed = CategorizationEngine.parseAmount(from: raw),
               parsed > 0 {
                return parsed
            }
        }

        // 2. Check any known 3-letter ISO currency code adjacent to a number (e.g. "EGP 250.00", "250.00 EGP")
        let knownCodes = Set(ExchangeRateService.fallbackRatesPerUSD.keys).union(ExchangeRateService.ratesPerUSD.keys)
        let isoPatterns = [
            (#"\b([A-Z]{3})\s*([0-9][0-9,\.]*)"#, 1, 2),
            (#"([0-9][0-9,\.]*)\s*([A-Z]{3})\b"#, 2, 1)
        ]
        for (pattern, codeGroup, amountGroup) in isoPatterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) {
                let range = NSRange(text.startIndex..<text.endIndex, in: text)
                for match in regex.matches(in: text, range: range) {
                    guard let codeRange = Range(match.range(at: codeGroup), in: text),
                          let amountRange = Range(match.range(at: amountGroup), in: text) else { continue }
                    let candidateCode = String(text[codeRange]).uppercased()
                    if knownCodes.contains(candidateCode),
                       let parsed = CategorizationEngine.parseAmount(from: String(text[amountRange])),
                       parsed > 0 {
                        return parsed
                    }
                }
            }
        }

        // 3. Fallback keyword & decimal amount patterns
        let fallbackPatterns = [
            #"(?:spent|paid|purchase|charged|debited|credited|received|amount|total)[^0-9]{0,12}([0-9][0-9,\.]*)"#,
            #"([0-9]+[\.,][0-9]{2})"#
        ]
        for pattern in fallbackPatterns {
            if let raw = firstCapture(pattern: pattern, in: text),
               let parsed = CategorizationEngine.parseAmount(from: raw),
               parsed > 0 {
                return parsed
            }
        }
        return nil
    }

    private static func extractSmartMerchant(from text: String) -> String? {
        // Common bank SMS phrasing: "at <Merchant> on ...", "to <Merchant>.", "from <Sender>"
        let patterns = [
            #"\bat\s+([A-Za-z0-9 &'\-\.]{2,40}?)(?:\s+(?:on|using|with|via|card|ending|for)\b|[\.,;\n]|$)"#,
            #"\bto\s+([A-Za-z0-9 &'\-\.]{2,40}?)(?:\s+(?:on|using|with|via|card|ending|for)\b|[\.,;\n]|$)"#,
            #"\bfrom\s+([A-Za-z0-9 &'\-\.]{2,40}?)(?:\s+(?:on|into|to)\b|[\.,;\n]|$)"#
        ]
        for pattern in patterns {
            if let match = firstCapture(pattern: pattern, in: text) {
                let cleaned = match.trimmingCharacters(in: .whitespacesAndNewlines)
                if !cleaned.isEmpty {
                    return cleaned
                }
            }
        }
        return nil
    }
}
